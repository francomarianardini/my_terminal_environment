#!/bin/bash
# Claude Code status line.
#
# Reads the status JSON on stdin and prints two lines. One `jq` call turns the
# JSON into shell variables (`eval`-ed below); everything after that is plain
# shell plus two `git` calls, so a refresh costs one jq start and two git runs.
# statusline-test.sh next to this file checks it against sample inputs.
#
# Every field is optional: Claude Code has moved keys around before
# (`worktree.*` -> `workspace.*`), so a missing key degrades to a placeholder
# rather than silently blanking the line.

# The status line runs with whatever PATH Claude Code hands it, so check the
# absolute path too; macOS ships jq there.
JQ=$(command -v jq || echo /usr/bin/jq)
if [ ! -x "$JQ" ]; then
  echo "statusline: jq not found"
  exit 0
fi

# `git status` refreshes the index when it can, taking index.lock; running
# that on every refresh races Claude's own commits and rebases.
export GIT_OPTIONAL_LOCKS=0
# Seconds `git status` may take before the counts are skipped, so a huge repo
# can't stall the status line.
GIT_STATUS_TIMEOUT=1

RESET=$'\033[0m'
DIM=$'\033[38;5;245m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
RED=$'\033[31m'
CYAN=$'\033[36m'
BLUE=$'\033[34m'
MAGENTA=$'\033[35m'

BAR_WIDTH=10
SEP='·'
# Below this session length the $/h figure is mostly noise from the first call.
RATE_MIN_MS=600000
# Context sizes that warn regardless of percentage, for 1M-token windows.
CTX_WARN_TOKENS=200000
CTX_CRIT_TOKENS=500000
# Cache hit ratio (%) below which the ratio and last miss cause are shown.
CACHE_HIT_WARN=90
SESSION_MAX=20

# --- JSON -> shell ---------------------------------------------------------
# Every field goes through `field`, whose `try` confines a bad value to that
# one variable: before this, a single unexpected type (say a string where a
# number was expected) failed the whole jq program and blanked model, effort,
# context and limits together. Numbers may arrive as numbers or numeric
# strings, timestamps as epoch seconds or ISO 8601. Strings go through @sh so
# they survive the eval; numbers come out bare and are tested with -n.
input=$(cat)
vars=$(printf '%s' "$input" | "$JQ" -r --argjson rate_min "$RATE_MIN_MS" '
  def field(name; f): try "\(name)=\(f)" catch "\(name)=";
  def n: if type == "number" then . elif type == "string" then (tonumber? // null) else null end;
  def num: n | if . == null then "" else tostring end;
  def pct: n | if . == null then "" else (round | tostring) end;
  def str: if type == "string" then . elif type == "number" then tostring else "" end | @sh;
  def epoch: if type == "number" then .
    elif type == "string" then (tonumber? // (sub("\\.[0-9]+"; "") | sub("[+-]00:?00$"; "Z") | fromdateiso8601?) // null)
    else null end;
  # Epoch -> local time, formatted here so a refresh needs no `date` runs.
  def clock(f): epoch | if . != null
    then strflocaltime(f) | sub("AM$"; "am") | sub("PM$"; "pm") else "" end | @sh;
  if type != "object" then error("not an object") else . end |
  [
    field("MODEL"; (.model | if type == "object" then (.display_name // .id) else . end)
                   | if type == "string" and . != "" then . else "unknown model" end | @sh),
    field("EFFORT"; .effort | if type == "object" then .level else . end | str),
    field("FAST"; if .fast_mode? == true then 1 else 0 end),
    # Compare against false explicitly: `//` treats false as missing.
    field("THINK_OFF"; if .thinking.enabled? == false then 1 else 0 end),
    field("AGENT"; .agent.name? | str),
    field("STYLE"; .output_style.name? | str),
    field("VIM"; .vim.mode? | str),
    field("CTX_PCT"; .context_window.used_percentage? | pct),
    field("CTX_IN"; .context_window.total_input_tokens? | num),
    field("CTX_SIZE"; .context_window.context_window_size? | num),
    # Seconds of cache life left, computed here because jq has `now` and
    # bash 3.2 has no $EPOCHSECONDS, which would cost a `date` run.
    field("CACHE_WARM"; .prompt_cache.warm? | if . == null then "" elif . then 1 else 0 end),
    field("CACHE_LEFT"; .prompt_cache.expires_at? | epoch | if . == null then "" else (. - now | floor | tostring) end),
    field("CACHE_REQS"; .prompt_cache.requests? | num),
    field("CACHE_HIT"; .prompt_cache.hit_ratio? | n | if . == null then null else . * 100 end | pct),
    field("CACHE_MISS"; .prompt_cache.last_miss_cause? | str),
    field("ADDED_DIRS"; .workspace.added_dirs? | if type == "array" then length else 0 end),
    field("OVER_200K"; if .exceeds_200k_tokens? == true then 1 else 0 end),
    field("COST"; .cost.total_cost_usd? | num),
    field("COST_RATE"; (.cost.total_cost_usd? | n) as $c | (.cost.total_duration_ms? | n) as $d
        | if $c != null and $d != null and $d >= $rate_min then $c / ($d / 3600000) else null end | num),
    field("DUR_MS"; .cost.total_duration_ms? | num),
    field("API_MS"; .cost.total_api_duration_ms? | num),
    field("LINES_ADD"; .cost.total_lines_added? | num),
    field("LINES_DEL"; .cost.total_lines_removed? | num),
    field("H5_PCT"; .rate_limits.five_hour.used_percentage? | pct),
    field("H5_RESET"; .rate_limits.five_hour.resets_at? | clock("%-I:%M%p")),
    field("D7_PCT"; .rate_limits.seven_day.used_percentage? | pct),
    field("D7_RESET"; .rate_limits.seven_day.resets_at? | clock("%a %-I%p")),
    field("CWD"; (.workspace.current_dir? // .cwd?) | str),
    field("PROJECT"; .workspace.project_dir? | str),
    field("SESSION"; .session_name? | str)
  ] | join("\n")
' 2>/dev/null)
# Keep the input that broke parsing (or yielded no model) for diagnosis.
if [ -z "$vars" ] || printf '%s\n' "$vars" | grep -qx "MODEL='unknown model'"; then
  dbg=${STATUSLINE_DEBUG_FILE:-$HOME/.claude/cache/statusline-last-bad.json}
  mkdir -p "$(dirname "$dbg")" 2>/dev/null && printf '%s\n' "$input" >"$dbg" 2>/dev/null
fi
eval "$vars"
: "${MODEL:=unknown model}"

# --- small formatters ------------------------------------------------------
threshold_color() {  # pct [warn] [crit]
  local pct=$1 warn=${2:-70} crit=${3:-90}
  if [ "$pct" -ge "$crit" ]; then printf '%s' "$RED"
  elif [ "$pct" -ge "$warn" ]; then printf '%s' "$YELLOW"
  else printf '%s' "$GREEN"; fi
}

bar() {
  local pct=$1 i=0 filled out=''
  [ "$pct" -lt 0 ] && pct=0
  [ "$pct" -gt 100 ] && pct=100
  filled=$((pct * BAR_WIDTH / 100))
  while [ $i -lt $BAR_WIDTH ]; do
    if [ $i -lt $filled ]; then out+='█'; else out+='░'; fi
    i=$((i + 1))
  done
  printf '%s' "$out"
}

fmt_tokens() {  # integer -> 1.2M / 42k / 731
  local n=$1 t
  if [ -z "$n" ]; then printf '?'
  elif [ "$n" -ge 1000000 ]; then
    t=$((n / 100000))
    if [ $((t % 10)) = 0 ]; then printf '%dM' $((t / 10))
    else printf '%d.%dM' $((t / 10)) $((t % 10)); fi
  elif [ "$n" -ge 1000 ]; then printf '%dk' $(((n + 500) / 1000))
  else printf '%d' "$n"; fi
}

fmt_dur() {  # milliseconds -> 1h06m / 22m
  local mins=$(($1 / 60000))
  if [ "$mins" -ge 60 ]; then printf '%dh%02dm' $((mins / 60)) $((mins % 60))
  else printf '%dm' "$mins"; fi
}

fmt_limit() {  # label pct reset detail
  # `5h ████░░░░░░ 46% (3:00pm)`, colored by pressure. With detail=0 this
  # collapses to a bare `7d 8%` so the secondary window can ride along
  # without doubling the line width; once that window is under pressure it
  # gains its reset day, e.g. `7d 82% (Mon 3pm)`. The reset time arrives
  # already formatted from jq.
  local label=$1 pct=$2 reset=$3 detail=$4 color out
  [ -n "$pct" ] || return 1
  color=$(threshold_color "$pct")
  if [ "$detail" = 0 ]; then
    out="$color$label $pct%"
    [ "$pct" -ge 70 ] && [ -n "$reset" ] && out+="$DIM ($reset)$color"
    printf '%s%s' "$out" "$RESET"
    return 0
  fi
  out="$color$label $(bar "$pct") $pct%"
  [ -n "$reset" ] && out+="$DIM ($reset)$color"
  printf '%s%s' "$out" "$RESET"
}

# --- line 1: session identity and budgets ----------------------------------
left=("🤖 $CYAN$MODEL$RESET")
[ -n "$EFFORT" ] && left+=("💪 $EFFORT")
[ "$THINK_OFF" = 1 ] && left+=("💭 ${DIM}off$RESET")
[ "$FAST" = 1 ] && left+=("⚡ fast")
[ -n "$AGENT" ] && left+=("🧩 $AGENT")

if [ -n "$CTX_PCT" ]; then
  # On a 1M window a percentage alone warns far too late, so absolute size
  # can also raise the color; whichever is worse wins.
  color=$(threshold_color "$CTX_PCT" 70 85)
  if [ -n "$CTX_IN" ] && [ "$color" != "$RED" ]; then
    if [ "$CTX_IN" -ge "$CTX_CRIT_TOKENS" ]; then color=$RED
    elif [ "$CTX_IN" -ge "$CTX_WARN_TOKENS" ]; then color=$YELLOW; fi
  fi
  detail=''
  if [ -n "$CTX_IN" ] && [ -n "$CTX_SIZE" ] && [ "$CTX_SIZE" != 0 ]; then
    detail="$DIM $(fmt_tokens "$CTX_IN")/$(fmt_tokens "$CTX_SIZE")$color"
  fi
  ctx="🧠 $color$(bar "$CTX_PCT") $CTX_PCT%$detail$RESET"
  [ "$OVER_200K" = 1 ] && ctx+=" $RED>200k$RESET"
  left+=("$ctx")
elif [ "$OVER_200K" = 1 ]; then
  left+=("🧠 $RED>200k$RESET")
fi

# How long until stepping away means the next message re-sends the whole
# context; the hit ratio and miss cause only show up once caching misbehaves.
if [ "$CACHE_WARM" = 0 ] || { [ -n "$CACHE_LEFT" ] && [ "$CACHE_LEFT" -le 0 ]; }; then
  left+=("🗄 ${RED}cold$RESET")
elif [ -n "$CACHE_LEFT" ]; then
  mins=$(((CACHE_LEFT + 59) / 60))
  if [ "$mins" -le 3 ]; then color=$RED
  elif [ "$mins" -le 10 ]; then color=$YELLOW
  else color=$GREEN; fi
  cache="🗄 $color${mins}m$RESET"
  if [ -n "$CACHE_HIT" ] && [ "${CACHE_REQS:-0}" -gt 0 ] && [ "$CACHE_HIT" -lt "$CACHE_HIT_WARN" ]; then
    cache+=" $YELLOW$CACHE_HIT% hit$RESET"
    [ -n "$CACHE_MISS" ] && cache+=" $DIM($CACHE_MISS)$RESET"
  fi
  left+=("$cache")
fi

if [ -n "$COST" ]; then
  cost=$(printf '💰 $%.2f' "$COST")
  [ -n "$COST_RATE" ] && cost+=$(printf ' %s($%.2f/h)%s' "$DIM" "$COST_RATE" "$RESET")
  left+=("$cost")
fi

# The 5h window is the one that actually bites, so it gets the bar and the
# reset clock; the 7d window stays a bare percentage until it is under
# pressure, to keep the line short.
five=$(fmt_limit 5h "$H5_PCT" "$H5_RESET" 1)
seven=$(fmt_limit 7d "$D7_PCT" "$D7_RESET" 0)
if [ -n "$five" ] && [ -n "$seven" ]; then
  # $SEP, not a literal `·` here: bash 3.2 (macOS /bin/bash) drops the lead
  # byte of a multibyte char written directly after a $VAR expansion.
  left+=("$five $DIM$SEP$RESET $seven")
elif [ -n "$five$seven" ]; then
  left+=("$five$seven")
fi

# --- line 2: location, repo state ------------------------------------------
cwd=${CWD:-$PWD}
project=${PROJECT:-$cwd}
abspath() { (cd "$1" 2>/dev/null && pwd -P); }

label=$(basename "${project%/}")
[ -n "$label" ] || label=$project
# Show where we are inside the project when it isn't the project root.
cwd_real=$(abspath "$cwd")
project_real=$(abspath "$project")
if [ -n "$cwd_real" ] && [ "$cwd_real" != "$project_real" ]; then
  case $cwd_real in
    "$project_real"/*) label+="/${cwd_real#"$project_real"/}" ;;
    *) label=$(basename "$cwd_real") ;;
  esac
fi
dir="📁 $BLUE$label$RESET"
[ "${ADDED_DIRS:-0}" -gt 0 ] && dir+=" $DIM+$ADDED_DIRS$RESET"
right=("$dir")

# One call for four facts: branch, repo root, and the two git dirs whose
# divergence is what actually identifies a linked worktree. No --path-format
# here: git 2.25 doesn't know it and echoes it as a result line, shifting
# everything after it.
if info=$(git -C "$cwd" rev-parse --abbrev-ref HEAD --show-toplevel \
             --absolute-git-dir --git-common-dir 2>/dev/null); then
  { read -r branch; read -r toplevel; read -r git_dir; read -r common_dir; } <<<"$info"

  if [ "$branch" = HEAD ]; then
    short=$(git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
    branch=${short:+detached@$short}
    branch=${branch:-detached}
  fi

  # Porcelain v2 marks an unchanged side with `.` rather than a space, and
  # its --branch header carries ahead/behind for free. No --show-stash: that
  # is git 2.35, so the stash count comes from the reflog file below instead.
  # macOS has no `timeout`, so perl's alarm, which survives the exec, kills a
  # slow run; the counts are then shown as unknown rather than as zero.
  slow=0
  st=$(perl -e 'alarm shift; exec @ARGV' "$GIT_STATUS_TIMEOUT" \
         git -C "$cwd" status --porcelain=v2 --branch 2>/dev/null) || slow=1
  read -r staged modified untracked ahead behind < <(
    printf '%s\n' "$st" | awk '
      /^# branch\.ab / { a = substr($3, 2); b = substr($4, 2); next }
      /^#/ { next }
      /^\? / { u++; next }
      /^[12u] / {
        x = substr($2, 1, 1); y = substr($2, 2, 1)
        if (x != ".") s++
        if (y != ".") m++
      }
      END { print s + 0, m + 0, u + 0, a + 0, b + 0 }'
  )

  # In the main working tree git_dir == common_dir; in a linked worktree the
  # former is <common>/worktrees/<name>. --git-common-dir may come back
  # relative to the repo, so anchor it on the cwd git actually ran in.
  case $common_dir in
    /*) common_abs=$(abspath "$common_dir") ;;
    *)  common_abs=$(abspath "$cwd/$common_dir") ;;
  esac

  # Stashes are shared by all worktrees, so they live under the common dir;
  # an in-progress operation is per worktree, so it lives under git_dir.
  stashes=0
  [ -f "$common_abs/logs/refs/stash" ] &&
    stashes=$(wc -l <"$common_abs/logs/refs/stash" | tr -d ' ')
  op=''
  if [ -d "$git_dir/rebase-merge" ] || [ -d "$git_dir/rebase-apply" ]; then op=rebase
  elif [ -f "$git_dir/MERGE_HEAD" ]; then op=merge
  elif [ -f "$git_dir/CHERRY_PICK_HEAD" ]; then op=cherry-pick
  elif [ -f "$git_dir/REVERT_HEAD" ]; then op=revert
  fi

  # ${VAR} before the arrows for the same bash 3.2 multibyte reason as $SEP.
  git_str="🌿 $MAGENTA$branch$RESET"
  [ -n "$op" ] && git_str+=" $RED$op$RESET"
  [ "$slow" = 1 ] && git_str+=" ${DIM}?…$RESET"
  [ "${ahead:-0}" -gt 0 ] && git_str+=" ${CYAN}↑$ahead$RESET"
  [ "${behind:-0}" -gt 0 ] && git_str+=" ${CYAN}↓$behind$RESET"
  [ "${staged:-0}" -gt 0 ] && git_str+=" $GREEN+$staged$RESET"
  [ "${modified:-0}" -gt 0 ] && git_str+=" $YELLOW~$modified$RESET"
  [ "${untracked:-0}" -gt 0 ] && git_str+=" $DIM?$untracked$RESET"
  [ "${stashes:-0}" -gt 0 ] && git_str+=" $DIM\$$stashes$RESET"
  right+=("$git_str")

  if [ "$(abspath "$git_dir")" != "$common_abs" ]; then
    right+=("🌳 $(basename "$toplevel")")
  fi
fi

[ -n "$STYLE" ] && [ "$STYLE" != default ] && right+=("🎨 $STYLE")
if [ -n "$SESSION" ]; then
  [ ${#SESSION} -gt $SESSION_MAX ] && SESSION="${SESSION:0:$((SESSION_MAX - 1))}…"
  right+=("📌 $DIM$SESSION$RESET")
fi

if [ "${LINES_ADD:-0}" -gt 0 ] || [ "${LINES_DEL:-0}" -gt 0 ]; then
  right+=("✏️ $GREEN+${LINES_ADD:-0}$RESET $RED-${LINES_DEL:-0}$RESET")
fi

if [ -n "$DUR_MS" ] && [ "$DUR_MS" -gt 0 ]; then
  dur="⏱️ $(fmt_dur "$DUR_MS")"
  [ -n "$API_MS" ] && [ "$API_MS" -gt 0 ] && dur+=" $DIM(api $(fmt_dur "$API_MS"))$RESET"
  right+=("$dur")
fi

# settings.json hides Claude Code's own vim indicator, so every mode shows
# here, INSERT included.
[ -n "$VIM" ] && right+=("$DIM$VIM$RESET")

# The status JSON carries no account, so read the logged-in one from Claude
# Code's own config (under $CLAUDE_CONFIG_DIR when that is set).
ACCOUNT_FILE=${STATUSLINE_ACCOUNT_FILE:-${CLAUDE_CONFIG_DIR:-$HOME}/.claude.json}
if [ -r "$ACCOUNT_FILE" ]; then
  # Plan label: Max's 5x/20x lives only in the rate-limit tier, Team's seat
  # type only in seatTier; unknown org types fall back to their raw name.
  account=$("$JQ" -r '
    .oauthAccount? // {} |
    (.emailAddress // empty) as $email |
    ((.organizationType // "") | sub("^claude_"; "")) as $type |
    ((.userRateLimitTier // .organizationRateLimitTier // "")
      | capture("(?<x>[0-9]+x)$").x? // "") as $mult |
    ((.seatTier // "") | sub("^team_"; "")) as $seat |
    (if $type == "" then ""
     elif $type == "pro" then "Pro"
     elif $type == "max" then "Max" + (if $mult != "" then " " + $mult else "" end)
     elif $type == "team" then "Team" + (if $seat != "" then " " + ($seat | (.[:1] | ascii_upcase) + .[1:]) else "" end)
     elif $type == "enterprise" then "Enterprise"
     else $type end) as $plan |
    $email + (if $plan != "" then " (" + $plan + ")" else "" end)
  ' "$ACCOUNT_FILE" 2>/dev/null)
  [ -n "$account" ] && right+=("👤 $DIM$account$RESET")
fi

join() { local sep=' │ ' out=$1; shift; for s in "$@"; do out+="$sep$s"; done; printf '%s' "$out"; }
printf '%s\n%s' "$(join "${left[@]}")" "$(join "${right[@]}")"

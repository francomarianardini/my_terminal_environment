# enabling BASH colors
export CLICOLOR=1
export LSCOLORS=ExFxCxDxBxegedabagacad
export GIT_PS1_SHOWDIRTYSTATE="1"

# redefining the BASH prompt
PS1='\[\033[00m\]# \
\[\033[31m\]\u\[\033[00m\]@\[\033[31m\]\h\[\033[00m\]:\[\033[34m\]\w\
\[\033[32m\]$(__git_ps1 " (%s)") \
\[\033[00m\][\t]\[\033[00m\]\n$ '

# key bindings (only for interactive BASH, works with iTerm, no with Terminal)
case "$-" in
*i*)
   # delete one word at a time while pressing opt-delete
   bind '"\M-d": backward-kill-word'
   # delete one line at a time while pressing cmd-delete
   bind '"^X\\x7f" backward-kill-line'
   ;;
*)  
   ;;
esac

# loading common shell settings
. ~/.shell_common

# loading other useful tools and aliases
. ~/.git_prompt
. ~/.alias_ssh

# enabling FZF (https://github.com/junegunn/fzf)
# please take this line before bash completion.
# otherwise it gives problems (try 'env')
#[ -f ~/.fzf.bash ] && source ~/.fzf.bash
eval "$(fzf --bash)"

# enabling BASH completions (installed via Brew)
[[ -r "/opt/homebrew/etc/profile.d/bash_completion.sh" ]] && . "/opt/homebrew/etc/profile.d/bash_completion.sh"

# iTerm2 shell integration
test -e "${HOME}/.iterm2_shell_integration.bash" && source "${HOME}/.iterm2_shell_integration.bash"



# Added by Antigravity CLI installer
export PATH="/Users/nardini/.local/bin:$PATH"

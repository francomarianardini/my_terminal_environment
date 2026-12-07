#!/opt/homebrew/bin/bash
#
# Push vim / nvim / screen / tmux settings to remote machines.
# Faster version of ~/.uploadEnvironmentFiles.sh:
#   - the files are packed ONCE into a tarball
#   - ONE ssh connection per host (unpacks the tarball remotely)
#   - hosts are updated in parallel, no sleeps
#   - failures are reported at the end (exit code != 0 if any host failed)
#
# Usage:
#   ~/.uploadDotfiles.sh                 # all machines in the list below
#   ~/.uploadDotfiles.sh host1 user@h2   # only the given hosts
#   MAX_JOBS=4 ~/.uploadDotfiles.sh      # limit parallelism (default 8)

set -uo pipefail

machines=(
	francomaria.nardini@sobigdatadgx.unipi.it
	francomarianardini@edge-nd1.isti.cnr.it
	francomaria.nardini@edge-mst1.isti.cnr.it
	nardini@xor.isti.cnr.it
	nardini@tokaji.isti.cnr.it
	nardini@cucciolo.isti.cnr.it
	seismic@cucciolo.isti.cnr.it
	nardini@cignale.isti.cnr.it
	francomaria@artes1.iit.cnr.it
	francomaria@artes2.iit.cnr.it
	francomaria@artes3.iit.cnr.it
	francomaria@beast.iit.cnr.it
	francomaria@wolverine.iit.cnr.it
	francomaria@storm.iit.cnr.it
	francomaria@xavier.iit.cnr.it
	nardini@pomino.isti.cnr.it
	nardini@bruciato.isti.cnr.it
	nardini@nuraghe.isti.cnr.it
	nardini@vesuvio.isti.cnr.it
	nardini@barbera1.isti.cnr.it
	nardini@barbera2.isti.cnr.it
	nardini@barbera3.isti.cnr.it
	nardini@barbera4.isti.cnr.it
	nardini@zipottero.isti.cnr.it
)

# Files to push, relative to $HOME. Missing ones are skipped with a warning.
files=(
	.vimrc.remote        # Vim 8.0-compatible vimrc, installed remotely as ~/.vimrc
	.vim/autoload        # vim-plug
	.config/nvim/init.vim
	.screenrc
	.tmux.conf
)

MAX_JOBS=${MAX_JOBS:-8}
SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10 -o ServerAliveInterval=10 -o ServerAliveCountMax=3)

(( $# > 0 )) && machines=("$@")

# ---------------------------------------------------------------- pack once
cd "$HOME" || exit 1
present=()
for f in "${files[@]}"; do
	if [[ -e $f ]]; then present+=("$f"); else echo "WARNING: ~/$f not found, skipped" >&2; fi
done
(( ${#present[@]} > 0 )) || { echo "nothing to upload" >&2; exit 1; }

workdir=$(mktemp -d)
trap 'command rm -rf "$workdir"' EXIT
tarball=$workdir/dotfiles.tgz

# COPYFILE_DISABLE / --no-mac-metadata / --no-xattrs: no ._* files or macOS
# xattrs that make GNU tar on Linux complain.
# -s (bsdtar): store ~/.vimrc.remote as .vimrc in the archive, so the remote
# machines get the Vim 8.0 version and the local ~/.vimrc is never uploaded.
COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs \
	-s '|^\.vimrc\.remote$|.vimrc|' \
	--exclude='*.old' -czf "$tarball" "${present[@]}" || exit 1

echo "Uploading: ${present[*]/#.vimrc.remote/.vimrc.remote (as .vimrc)}"
echo "To ${#machines[@]} host(s), $MAX_JOBS in parallel"
echo

# ---------------------------------------------------------------- push
push() {
	local host=$1 log=$workdir/${1//[^A-Za-z0-9._-]/_}.log
	if ssh "${SSH_OPTS[@]}" "$host" \
		'mkdir -p ~/.vim ~/.config/nvim && tar -xzf - -C ~' \
		< "$tarball" > "$log" 2>&1; then
		echo "  OK    $host"
	else
		echo "  FAIL  $host: $(tail -n 1 "$log")"
		touch "$log.failed"
	fi
}

for host in "${machines[@]}"; do
	while (( $(jobs -rp | wc -l) >= MAX_JOBS )); do wait -n; done
	push "$host" &
done
wait

shopt -s nullglob
failures=("$workdir"/*.failed)
failed=${#failures[@]}

echo
echo "Done: $(( ${#machines[@]} - failed )) ok, $failed failed"
(( failed == 0 ))

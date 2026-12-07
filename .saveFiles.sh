#!/opt/homebrew/bin/bash
#
# Back up shell / editor / tool configuration files to DEST_DIR.
# Override the destination with:  DEST_DIR=/some/dir ~/.saveFiles.sh

set -u

DEST_DIR="${DEST_DIR:-$HOME/Docs-WORK/Software/my_terminal_environment}"

cd ~ || exit 1
[ -d "$DEST_DIR" ] || { echo "ERROR: destination $DEST_DIR does not exist" >&2; exit 1; }

failed=0

# save SRC [DEST_NAME]  -- copy SRC into DEST_DIR (optionally renaming it)
save() {
	if ! cp -R "$1" "$DEST_DIR/${2:-}"; then
		echo "FAILED: $1" >&2
		failed=$((failed + 1))
	fi
}

# bash and zsh stuff...
save .bashrc
save .bash_profile
save .zshrc
save .git_prompt
save .shell_common
save .alias_ssh
for f in ~/.oh-my-zsh/themes/FM*; do save "$f"; done
save .p10k.zsh

# vim, nvim, screen, tmux stuff...
save .vimrc
save .vimrc.remote
save .gvimrc
save .ideavimrc
save .vim/vimcheat
save .config/nvim
save .screenrc
save .screenrc_v5
save .tmux.conf

# git and ssh stuff (ssh: config only, never keys)...
save .gitconfig
save .config/git/ignore              git_ignore_global
save .ssh/config                     ssh_config

# iTerm2 stuff...
save .iterm2/com.googlecode.iterm2.plist

# TextMate 2.0 stuff...
save .tm_properties
save .tm_properties_global

# htop stuff...
save .config/htop/htoprc
save .config/htop/htoprc-remote

# other tools (gh: config.yml only, hosts.yml holds tokens)...
save .config/gh/config.yml           gh_config.yml
save .config/fastfetch/config.jsonc  fastfetch_config.jsonc
save .config/micro/bindings.json     micro_bindings.json
save .config/zed/settings.json       zed_settings.json

# Claude Code stuff...
save .claude/settings.json           claude_settings.json
save .claude/statusline-command.sh   claude_statusline-command.sh

# my scripts...
save .saveFiles.sh
save .uploadDotfiles.sh
save .uploadEnvironmentFiles.sh

if [ "$failed" -gt 0 ]; then
	echo "$failed file(s) failed to copy" >&2
	exit 1
fi
echo "All files saved to $DEST_DIR"
exit 0

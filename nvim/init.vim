set runtimepath^=~/.vim runtimepath+=~/.vim/after
let &packpath = &runtimepath
source ~/.vimrc

" NOTE: nvim-specific settings (clipboard, Alt+arrow maps, ...) live in ~/.vimrc
" under 'if has("nvim")', so all configuration stays in a single file.


" ***** Neovide (GUI) *****
" Neovide reads init.vim, not ginit.vim, so its settings live here
if exists('g:neovide')
	set guifont=Source\ Code\ Pro:h16
	set linespace=5
	let g:neovide_input_use_logo = v:true
endif

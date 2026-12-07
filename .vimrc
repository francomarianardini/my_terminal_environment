" ***** VIM file *****
" author: Franco Maria Nardini (francomaria.nardini@isti.cnr.it)


" ***** main behavior *****
" no compatibility with VI (implied by a found vimrc, but kept for 'vim -u <file>')
set nocompatible
" set character encoding, UTF-8 by default (set early, before anything that
" depends on it)
set encoding=utf-8
" English messages regardless of the system locale
language messages en_US.UTF-8
" nvim: disable unused remote-plugin providers (silences :checkhealth warnings)
if has('nvim')
	let g:loaded_node_provider = 0
	let g:loaded_perl_provider = 0
	let g:loaded_python3_provider = 0
	let g:loaded_ruby_provider = 0
endif
" filetype detection/plugins/indent and syntax highlighting are enabled by
" plug#end() (see the vim-plug section below)
" modeline off to prevent vulnerabilities on untrusted files
set nomodeline
" new files use unix line endings; existing dos files are still detected
set fileformats=unix,dos


" ***** look and feel *****
"colorscheme default
"set background=light
"set background=dark


" ***** general options *****
" number of lines above/below the cursor when scrolling
set scrolloff=5
" disable VIM changing term title
set notitle
" do not show the current mode in the command line: airline already shows it
set noshowmode
" show matching parenthesis
set showmatch
set matchtime=3
" show command while typing it
set showcmd
" when off a buffer is unloaded when it is abandoned
" when on a buffer becomes hidden when it is abandoned
set hidden
" enables command autocompletion
set wildmenu
" defines how to autocomplete
" - first <Tab> completes to the longest common string and lists all matches
" - next <Tab> cycles through the matches in the wildmenu (horizontal bar)
set wildmode=longest:list,full
" if on the error message will attempt to either sound a beep or flash screen
"set noerrorbells
" if on VIM will flash its screen instead of sounding a beep
"set visualbell
" disable all bells (replaces noerrorbells + visualbell, Vim 8+)
set belloff=all
" shows the cursor line and column
"set cursorline
"set cursorcolumn
" prevent from changing the current column when jumping to other lines
set nostartofline
" fast scrolling when a fast terminal is available (no-op in Vim 8+)
"set ttyfast

" enable the mouse in all modes (click, scroll, select). note: Vim takes over
" mouse selection from the terminal; hold Option (iTerm2) for a native selection
set mouse=a
" yank/delete/put go through the system clipboard
if !has('nvim')
	set ttymouse=sgr
	" macOS: '*' is the system clipboard ('unnamedplus'/'autoselect' need X11)
	set clipboard=unnamed
else
	" nvim: always use the system clipboard for all yank/delete/put operations
	set clipboard=unnamedplus
endif
" prevent visual-mode paste from overwriting the yank register
"xnoremap p "_dP

" shows the ruler (bottom, right corner). not needed with status line below
set noruler
"set ruler
" colors a specific column
set colorcolumn=+1
" makes the backspace work like in most other programs
set backspace=indent,eol,start
" sets the height of the command line
set cmdheight=1
" sets the default shell used in VIM
"set shell=/usr/local/bin/bash\ --norc --noprofile
" sets when the line with tab labels will be displayed: 2, always
set showtabline=2
" set line numbers (and relative numbers) in the editor
set number
set relativenumber
set nrformats-=octal
" always show the sign column so marks (vim-signature) don't shift the text
set signcolumn=yes

" disable .viminfo file
"set viminfo=""
" enable .viminfo file (two separate files for vim and nvim: formats differ).
" nvim keeps its default shada location (~/.local/state/nvim/shada), next to undo
if has('nvim')
	set shada='50,f0,<1000,s100,:20
else
	set viminfo='50,f0,<1000,s100,:20,n~/.vim/viminfo
endif

" saves undos after file closes
set undofile
" where to save undo histories. nvim keeps its default (~/.local/state/nvim/undo)
" because its undo file format is incompatible with Vim's (E824)
if !has('nvim')
	set undodir=~/.vim/undodir
endif
" sets number of undos and number of lines to save
set undolevels=1000
set undoreload=10000
" create undodir if it doesn't exist
if !isdirectory(&undodir)
  call mkdir(&undodir, 'p', 0700)
endif

" ***** auto save/read on focus change *****
" save all buffers when losing focus; reload files changed on disk when coming
" back (in terminals too: iTerm2 reports focus changes to Vim 9 and nvim)
set autoread
augroup AutoSave
  autocmd!
  autocmd FocusLost * silent! wa
  autocmd FocusGained,BufEnter * silent! checktime
augroup END


" ***** spell checking *****
" wrapped in augroup to prevent duplicate autocmds on vimrc re-source
augroup spell_filetypes
  autocmd!
  autocmd FileType tex,markdown,text setlocal spell
augroup END
"set spell spelllang=en_us
"set spell spelllang=en_gb


" ***** folding options *****
set foldmethod=indent
set foldnestmax=10
set nofoldenable
set foldlevel=2


" ***** indentation options *****
" using real tabs (4 columns wide) everywhere. note: these settings alone do NOT
" give "tabs for indentation, spaces for alignment": <Tab> mid-line still
" inserts a tab character. that needs a plugin (e.g. Smart-Tabs).
" - see: http://dmitryfrank.com/articles/indent_with_tabs_align_with_spaces
" insert real tab characters, do not expand them to spaces
set noexpandtab
" at the start of a line <Tab>/<BS> use 'shiftwidth'; elsewhere 'softtabstop'.
" (with shiftwidth == softtabstop == tabstop this makes no visible difference)
set smarttab
" setting values for tabs and soft-tabs
set tabstop=4
set shiftwidth=4
set softtabstop=4
" copy indent from previous line
set copyindent
" avoids tabs when copy/paste
" - it has been commented to allow move by screen line in insert mode
"set paste
" enables/disables insert (paste) mode (not supported by nvim)
" (deprecated: bracketed paste handles this natively in Vim 8.2+)
"if !has('nvim')
"	set pastetoggle=<F2>
"endif

" **** searching and replacing *****
" ignore case (with a smart approach)
set ignorecase
" if searching all lowercase, search case-insensitive.
" if any characters are uppercase, search case-sensitive.
set smartcase
" incremental search
set incsearch
" highlighting search results
set hlsearch
" begin search from top of file when nothing is found anymore
set wrapscan

" ***** long lines and wrapping *****
" wrapping long lines to multiple lines
" (in visual mode, ipJ reformat the paragraph from hard-wrapped to soft-wrapped)
set wrap
" word-level line breaking
set linebreak
set textwidth=80
"set wrapmargin=2
if has('breakindent')
	set breakindent
endif
set showbreak=\\\\
" (re-applied per filetype after plug#end, since ftplugins overwrite it)
set formatoptions=qrn1j
" setting hard wrapping ('gq' formats to 80 columns)
" set nowrap
" set formatoptions=qrn1t


" ***** print invisible chars *****
" print invisible chars (list/nolist)
" display tabs and trailing spaces
set list listchars=tab:>-,trail:.,extends:>,precedes:<


" ***** status line *****
"set laststatus=2
"set statusline=
"set statusline +=%{(mode()=='n')?'\ \ NORMAL':''}
"set statusline +=%{(mode()=='i')?'\ \ INSERT':''}
"set statusline +=%{(mode()=='r')?'\ \ RPLACE':''}
"set statusline +=%{(mode()=='v')?'\ \ VISUAL':''}
"set statusline +=\ ◇\ [%n]                        " buffer number
"set statusline +=\ ◇\ %f                          " relative file path
"set statusline +=\ ◇\ %{&ff}%y%h%m%r%w            " file format and modifiers
"set statusline +=\ ◇\ %{&fenc==\"\"?&enc:&fenc}   " file encoding
"set statusline +=\ ◇\ %{&spelllang}               " spell language
"set statusline +=\ ◇\ paste:%{&paste}             " paste mode on/off
"set statusline +=%=%3l/%L\ (%P)                   " current line, total lines, percentage
"set statusline +=\ ◇\ %2c,%v                      " real/virtual column number
"set statusline +=\ ◇\ 0x%04b\                     " char value (%04B, hex mode)


" ***** leader key *****
" pin <Leader> explicitly (same as Vim's default) since many maps rely on it
let mapleader='\'


" ***** remapping keys for better search *****
" 'very magic' regex for both forward and backward search (kept symmetric)
nnoremap / /\v
xnoremap / /\v
nnoremap ? ?\v
xnoremap ? ?\v
" also redraws the screen, since <C-l> is remapped to split movement below
nnoremap <silent> <Leader><space> :nohlsearch<Bar>redraw!<CR>
" setting global replacement
"set gdefault


" ***** for newbies: disabling arrow keys *****
"nnoremap <Up> <nop>
"nnoremap <Down> <nop>
"nnoremap <Left> <nop>
"nnoremap <Right> <nop>
"inoremap <Up> <nop>
"inoremap <Down> <nop>
"inoremap <Left> <nop>
"inoremap <Right> <nop>


" ***** remapping buffer movements *****
" <Leader> prefix (default '\') so we don't shadow the 'b' (back-word) motion
" or add a 'timeoutlen' delay to it.
nnoremap <Leader>bc :enew<CR>
nnoremap <Leader>bn :bnext<CR>
nnoremap <Leader>bp :bprev<CR>
nnoremap <Leader>bf :bfirst<CR>
nnoremap <Leader>bl :blast<CR>


" ***** remapping tab movements *****
" <Leader> prefix so we don't shadow the 't{char}' (till) motion (tf, tl, ...).
nnoremap <Leader>tc :tabnew<Space>
nnoremap <Leader>tn :tabnext<CR>
nnoremap <Leader>tp :tabprev<CR>
nnoremap <Leader>tf :tabfirst<CR>
nnoremap <Leader>tl :tablast<CR>


" ***** split behavior and movements *****
" open new vertical splits to the right and horizontal splits below
set splitright
set splitbelow
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l


" ***** remapping keys to move by screen lines *****
" with a count (e.g. 5j, read off relativenumber) move by real lines instead
nnoremap <expr> j v:count ? 'j' : 'gj'
nnoremap <expr> k v:count ? 'k' : 'gk'
xnoremap <expr> j v:count ? 'j' : 'gj'
xnoremap <expr> k v:count ? 'k' : 'gk'
nnoremap <Down> gj
nnoremap <Up> gk
xnoremap <Down> gj
xnoremap <Up> gk
inoremap <Down> <C-o>gj
inoremap <Up> <C-o>gk


" ***** remapping alt+right, alt+left to move one word forward, backward
" ***** this works in Insert, Normal and Visual mode!
" Keep <Esc> snappy: with 'ttimeout' on, a bare <Esc> resolves as a key code in
" ~10ms instead of waiting the full 'timeoutlen' (1s) the way a raw <Esc>-prefixed
" *mapping* would. That wait was the insert-mode exit lag from 'inoremap <ESC>F'.
set ttimeout
set ttimeoutlen=10
if !has('nvim')
	" iTerm2 sends <Esc>F / <Esc>B for Alt+Right / Alt+Left. Bind those exact
	" bytes to the settable key names <M-F> / <M-B>, then map them. (Meta+arrow
	" names like <M-Right> are NOT settable in Vim -> E518, so we use the letter
	" forms that match the bytes the terminal actually sends.)
	execute "set <M-F>=\<Esc>F"
	execute "set <M-B>=\<Esc>B"
	inoremap <M-F> <C-o>w
	inoremap <M-B> <C-o>b
	nnoremap <M-F> <S-Right>
	nnoremap <M-B> <S-Left>
	xnoremap <M-F> <S-Right>
	xnoremap <M-B> <S-Left>
	" iTerm2 sends <Esc><Del> (0x7f) for Alt+Backspace. <M-BS> is not settable
	" either, so bind the bytes to the spare key code <F37> and map that;
	" <M-BS> covers MacVim, which sends it natively. Both delete the previous word.
	execute "set <F37>=\<Esc>\x7f"
	inoremap <F37> <C-w>
	inoremap <M-BS> <C-w>
else
	" nvim receives iTerm2's <Esc>F / <Esc>B (Alt+Right / Alt+Left) as the
	" keysyms <M-F> / <M-B>, so map those for word motion to match the Vim
	" side above (no 'set <M-..>=' needed: nvim parses Alt natively). <A-BS>
	" (Alt+Backspace -> <Esc><BS>) deletes the previous word in insert mode.
	inoremap <A-BS> <C-w>
	inoremap <M-F> <C-o>w
	inoremap <M-B> <C-o>b
	nnoremap <M-F> <S-Right>
	nnoremap <M-B> <S-Left>
	xnoremap <M-F> <S-Right>
	xnoremap <M-B> <S-Left>
endif

" ***** remapping ESC to 'jj' *****
inoremap jj <ESC>


" ***** auto-bracketing *****
" removed due to the use of auto-pairs
":inoremap ( ()<Esc>i
":inoremap [ []<Esc>i
":inoremap { {}<Esc>i
":inoremap $ $$<Esc>i


" ***** adding fzf support *****
" removed because of the fzf plugin used.
"set rtp+=/usr/local/opt/fzf


" ***** setting up the terminal window *****
" (termguicolors is set in the colorscheme section below)
" Open at the bottom, 12 lines high
" :botright terminal ++rows=12
" Or open on the right
" :vertical terminal
set shell=/opt/homebrew/bin/bash
" Esc switches to Terminal-Normal mode, like leaving insert mode. this takes
" Esc away from shell programs that use it (vi-mode, less, ...), except in the
" Claude and fzf windows, which need it themselves (interrupt / cancel)
function! s:TerminalEsc() abort
	if bufname() =~# 'claude-code' || &filetype ==# 'fzf'
		return "\<Esc>"
	endif
	return has('nvim') ? "\<C-\>\<C-n>" : "\<C-W>N"
endfunction
tnoremap <expr> <Esc> <SID>TerminalEsc()


" ***** adding a link to the GNU tar utility *****
if executable('/opt/homebrew/bin/gtar')
	let g:tar_cmd="/opt/homebrew/bin/gtar"
endif


" ***** adding lookup to Dictionary.app *****
" Use \d on top of a word to look it up in Dictionary.app
nnoremap <silent> <Leader>d :execute 'silent !open ' . shellescape('dict://' . expand('<cword>'))<Bar>redraw!<CR>


" ***** plugin manager: vim-plug *****
call plug#begin('~/.vim/plugged')
" *** NOT USED ***
" the original monokai colorscheme
"Plug 'sickill/vim-monokai'
" my favorite colorscheme
"Plug 'tomasr/molokai'
" a new version of my favorite colorscheme, not correctly working on latex
"Plug 'patstockwell/vim-monokai-tasty'
" Dracula colorscheme
"Plug 'dracula/vim', { 'as': 'dracula' }
" easy surrounding (not autocomplete)
"Plug 'tpope/vim-surround'
" *** END OF NOT USED ***
"
" an improved version of the monokai colorscheme above
Plug 'crusoexia/vim-monokai'
"Plug 'chriskempson/base16-vim'
" Autoclose brackets, parenthesis, etc.
Plug 'LunarWatcher/auto-pairs'
" latex environment
Plug 'lervag/vimtex'
" file manager
Plug 'preservim/nerdtree', { 'on': ['NERDTree', 'NERDTreeToggle', 'NERDTreeFind'] }
" managing tags
Plug 'preservim/tagbar'
" managing marks
" vim-signature is a plugin to place, toggle and display marks.
Plug 'kshenoy/vim-signature'
" vim-markbar open a sidebar that shows you every mark from the buffer.
Plug 'Yilin-Yang/vim-markbar'
" easy access to registers
Plug 'junegunn/vim-peekaboo'
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
" FZF plugin
Plug 'junegunn/fzf', { 'do': { -> fzf#install() } }
Plug 'junegunn/fzf.vim'
" adding Claude Code in VIM
" (Vim only: it needs Vim's +terminal and errors out at nvim startup)
Plug 'rishi-opensource/vim-claude-code', has('nvim') ? { 'on': [] } : {}
" its bracketed-paste map (tnoremap <Esc>[200~) makes a bare <Esc> wait for
" more keys instead of reaching Claude; paste still works via <C-v> / Cmd-V
let g:claude_code_bracketed_paste = 0
call plug#end()


" ***** per-filetype overrides *****
" defined after plug#end() so they run after the ftplugins they override
augroup filetype_overrides
  autocmd!
  " keep the global formatoptions instead of the ftplugin's own (other
  " filetypes, e.g. gitcommit, keep their ftplugin defaults)
  autocmd FileType tex,markdown,c,python,text setlocal formatoptions=qrn1j
augroup END


" ***** colorscheme customization *****
" * monokai colorscheme
" termguicolors must be set before colorscheme to render colors correctly
set termguicolors
" custom highlights, re-applied every time a colorscheme is (re)loaded.
" must be defined before the 'colorscheme' command below.
augroup custom_highlights
  autocmd!
  " remove bold font from directory listing (NERDTree)
  autocmd ColorScheme * highlight Directory term=NONE cterm=NONE gui=NONE
  " vim-signature mark color
  autocmd ColorScheme * highlight SignatureMarkText guifg=White ctermfg=White
  " terminal windows use the same colors as the main ones (Vim only: nvim's
  " terminal buffers already use Normal)
  if !has('nvim')
    autocmd ColorScheme * highlight! link Terminal Normal
  endif
augroup END
colorscheme monokai
" * molokai colorscheme
"let g:molokai_original=1
"let g:rehash256=1
"colorscheme molokai
" remove bold font from status line (molokai theme)
"highlight StatusLine term=reverse cterm=reverse gui=reverse

" * monokai-tasty colorscheme
"let g:vim_monokai_tasty_italic = 1
"colorscheme vim-monokai-tasty
"colorscheme dracula
"
" redefine cursorline and cursorcolumn look and feel
"hi CursorLine cterm=underline,bold ctermfg=white ctermbg=NONE gui=underline,bold guifg=white guibg=NONE
"hi CursorLine cterm=underline ctermbg=NONE gui=underline guibg=NONE


" ***** vimtex customization *****
let g:vimtex_view_method = 'skim'
" force filetype to avoid using 'plaintex'
let g:tex_flavor = "latex"
" allow to focus on QuickFixList only on errors
let g:vimtex_quickfix_mode = 0
" disabling imaps for math mode. now back to a normal use of "`".
let g:vimtex_imaps_enabled = 0


" ***** NERDtree customization *****
" <Leader>n prefix rather than <C-n>, which would delay Vim's own <C-n>
nnoremap <Leader>nn :NERDTreeToggle<CR>
nnoremap <Leader>nf :NERDTreeFind<CR>
" wrapped in augroup to prevent duplicate autocmds on vimrc re-source
augroup nerdtree_auto
  autocmd!
  " automatically close MacVIM if NERDtree is the only window left open
  " (feedkeys instead of a direct :q, which can raise E1312 inside BufEnter)
  autocmd BufEnter * if tabpagenr('$') == 1 && winnr('$') == 1 && exists('b:NERDTree') && b:NERDTree.isTabTree() | call feedkeys(":quit\<CR>:\<BS>") | endif
  " open NERDTree automatically when vim starts up on opening a directory
  autocmd StdinReadPre * let s:std_in=1
  autocmd VimEnter * if argc() == 1 && isdirectory(argv()[0]) && !exists("s:std_in") | exe 'NERDTree' argv()[0] | wincmd p | ene | endif
augroup END
"let NERDTreeMinimalUI = 1
"let NERDTreeQuitOnOpen = 1
" change the selected dir to root dir, once file is selected
let g:NERDTreeChDirMode = 2


" ***** tagbar customization *****
" <Leader>tt toggles tagbar (keeps Vim's <C-t> tag-stack pop intact)
nnoremap <Leader>tt :TagbarToggle<CR>
" sort tags according to their order in the source file
let g:tagbar_sort = 0
if executable('/opt/homebrew/bin/ctags')
	let g:tagbar_ctags_bin='/opt/homebrew/bin/ctags'
endif


" ***** vim-signature customization *****
" SignatureMarkText highlight: see the custom_highlights augroup above


" ***** vim-markbar customization *****
let g:markbar_persist_mark_names = v:false
nmap <Leader>m <Plug>ToggleMarkbar

"if !has('nvim')
" disabled to avoid saving marks in the .viminfo file
"set viminfo+=!
"nmap <C-m><C-m> <Plug>ToggleMarkbar
"else
" disabled to avoid saving marks in the .viminfo file
"set shada+=!
"nmap <Leader>m <Plug>ToggleMarkbar
"endif


" ***** vim-airline customization *****
let g:airline_symbols_ascii = 1
let g:airline#extensions#tabline#enabled = 1
let g:airline#extensions#tabline#buffer_min_count = 1
let g:airline#extensions#tabline#tab_min_count = 1
let g:airline#extensions#tabline#formatter = 'unique_tail'


" ***** FZF customization *****
nnoremap <C-p> :Files<Cr>
" <Leader>f rather than <C-f>, which would shadow Vim's page-down
nnoremap <Leader>f :Rg<CR>


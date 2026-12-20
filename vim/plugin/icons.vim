" copying nvim-web-devicons' icons and colors, so vim matches nvim
let s:icons = {
      \ 'py': ['', '#ffbc03'],
      \ 'ipynb': ['', '#f57d01'],
      \ 'mojo': ['', '#ff4c1f'],
      \ 'js': ['', '#cbcb41'],
      \ 'ts': ['', '#519aba'],
      \ 'tsx': ['', '#1354bf'],
      \ 'jsx': ['', '#20c2e3'],
      \ 'json': ['', '#cbcb41'],
      \ 'md': ['', '#dddddd'],
      \ 'html': ['', '#e44d26'],
      \ 'css': ['', '#663399'],
      \ 'scss': ['', '#f55385'],
      \ 'lua': ['', '#51a0cf'],
      \ 'vim': ['', '#019833'],
      \ 'sh': ['', '#4d5a5e'],
      \ 'zsh': ['', '#89e051'],
      \ 'bash': ['', '#89e051'],
      \ 'c': ['', '#599eff'],
      \ 'cpp': ['', '#519aba'],
      \ 'h': ['', '#a074c4'],
      \ 'hpp': ['', '#a074c4'],
      \ 'cu': ['', '#89e051'],
      \ 'cuh': ['', '#a074c4'],
      \ 'go': ['', '#00add8'],
      \ 'rs': ['', '#dea584'],
      \ 'rb': ['', '#701516'],
      \ 'java': ['', '#cc3e44'],
      \ 'kt': ['', '#7f52ff'],
      \ 'swift': ['', '#e37933'],
      \ 'txt': ['󰈙', '#89e051'],
      \ 'yml': ['', '#d70000'],
      \ 'yaml': ['', '#d70000'],
      \ 'toml': ['', '#9c4221'],
      \ 'lock': ['', '#bbbbbb'],
      \ 'sql': ['', '#dad8d8'],
      \ 'csv': ['', '#89e051'],
      \ 'png': ['', '#a074c4'],
      \ 'jpg': ['', '#a074c4'],
      \ 'svg': ['󰜡', '#ffb13b'],
      \ 'pdf': ['', '#b30b00'],
      \ 'zip': ['', '#eca517'],
      \ 'Makefile': ['', '#6d8086'],
      \ 'Dockerfile': ['󰡨', '#458ee6'],
      \ 'LICENSE': ['', '#d0bf41'],
      \ 'default': ['', '#6d8086'],
      \ }

function! s:Key(path) abort
  let name = fnamemodify(a:path, ':t')
  let key = has_key(s:icons, name) ? name : fnamemodify(name, ':e')
  " mapping mojo's emoji extension, since keys also name highlight groups
  let key = key ==# '🔥' ? 'mojo' : key
  return has_key(s:icons, key) ? key : 'default'
endfunction
function! FileIcon(path) abort
  let key = s:Key(a:path)
  return [s:icons[key][0], 'FileIcon_' . key]
endfunction
function! FileIconBar() abort
  " status line code runs inside the window it draws for
  let key = s:Key(bufname())
  let active = win_getid() == str2nr(g:actual_curwin)
  return '%#FileIconBar' . (active ? '' : 'NC') . '_' . key . '#' . s:icons[key][0] . '%*'
endfunction
" reading fg for reverse-video themes, which keep the bar's background there
function! s:BarBg(group) abort
  let id = synIDtrans(hlID(a:group))
  let bg = synIDattr(id, synIDattr(id, 'reverse', 'gui') ? 'fg#' : 'bg#', 'gui')
  return bg =~# '^#' ? bg : 'NONE'
endfunction
function! s:IconColors() abort
  let [bar, bar_nc] = [s:BarBg('StatusLine'), s:BarBg('StatusLineNC')]
  for [key, val] in items(s:icons)
    execute 'hi FileIcon_' . key 'guifg=' . val[1]
    execute 'hi FileIconBar_' . key 'guifg=' . val[1] 'guibg=' . bar
    execute 'hi FileIconBarNC_' . key 'guifg=' . val[1] 'guibg=' . bar_nc
  endfor
endfunction
" defining the colors first, since prop types need their highlight groups
call s:IconColors()
for s:key in keys(s:icons)
  call prop_type_add('FileIcon_' . s:key, {'highlight': 'FileIcon_' . s:key})
endfor
augroup file_icons
  autocmd!
  autocmd ColorScheme * call s:IconColors()
augroup END

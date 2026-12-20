let s:tree = {'open': {}, 'items': []}
call prop_type_add('TreeFolder', {'highlight': 'Directory'})
function! s:TreeItems(dir, depth) abort
  " hiding dotfiles, as Neo-tree does
  let names = readdir(a:dir, {n -> n !~# '^\.'})
  let dirs = filter(copy(names), {_, n -> isdirectory(a:dir . '/' . n)})
  let files = filter(copy(names), {_, n -> !isdirectory(a:dir . '/' . n)})
  let items = []
  for n in dirs + files
    let path = a:dir . '/' . n
    let isdir = isdirectory(path)
    let open = isdir && get(s:tree.open, path, 0)
    let [icon, group] = isdir ? [open ? "\ue5fe" : "\ue5ff", 'TreeFolder'] : FileIcon(n)
    let indent = repeat('  ', a:depth)
    call add(items, {'path': path, 'dir': isdir, 'text': indent . icon . ' ' . n,
          \ 'props': [{'col': len(indent) + 1, 'length': len(icon), 'type': group}]})
    if open
      let items += s:TreeItems(path, a:depth + 1)
    endif
  endfor
  return items
endfunction
function! s:TreeRedraw(id, path) abort
  let s:tree.items = s:TreeItems(s:tree.root, 0)
  call popup_settext(a:id,
        \ map(copy(s:tree.items), {_, i -> {'text': i.text, 'props': i.props}}))
  let lnum = index(map(copy(s:tree.items), 'v:val.path'), a:path) + 1
  call win_execute(a:id, 'normal! ' . max([lnum, 1]) . 'G')
endfunction
function! s:TreeFilter(id, key) abort
  if a:key ==# 'q' || empty(s:tree.items)
    call popup_close(a:id, -1)
    return 1
  endif
  let item = s:tree.items[line('.', a:id) - 1]
  if index(["\<CR>", ' ', 'l'], a:key) >= 0
    if item.dir
      let s:tree.open[item.path] = !get(s:tree.open, item.path, 0)
      call s:TreeRedraw(a:id, item.path)
    else
      call popup_close(a:id, line('.', a:id))
    endif
  elseif a:key ==# 'h'
    let target = item.dir && get(s:tree.open, item.path, 0)
          \ ? item.path : fnamemodify(item.path, ':h')
    if target !=# s:tree.root
      let s:tree.open[target] = 0
      call s:TreeRedraw(a:id, target)
    endif
  else
    return popup_filter_menu(a:id, a:key)
  endif
  return 1
endfunction
function! s:TreeChoose(id, result) abort
  if a:result > 0
    execute 'edit' fnameescape(fnamemodify(s:tree.items[a:result - 1].path, ':~:.'))
  endif
endfunction
function! s:TreeFloat() abort
  let s:tree.root = getcwd()
  let current = expand('%:p')
  let dir = fnamemodify(current, ':h')
  while stridx(dir, s:tree.root . '/') == 0
    let s:tree.open[dir] = 1
    let dir = fnamemodify(dir, ':h')
  endwhile
  let id = popup_menu([], {
        \ 'title': ' ' . fnamemodify(s:tree.root, ':t') . ' ',
        \ 'filter': function('s:TreeFilter'),
        \ 'callback': function('s:TreeChoose'),
        \ 'highlight': 'Normal',
        \ 'borderhighlight': ['Comment'],
        \ 'borderchars': ['─', '│', '─', '│', '╭', '╮', '╯', '╰'],
        \ 'padding': [0, 1, 0, 1],
        \ 'minwidth': &columns / 2, 'maxwidth': &columns / 2,
        \ 'minheight': &lines / 2, 'maxheight': &lines / 2,
        \ })
  call s:TreeRedraw(id, current)
endfunction
nnoremap <silent> <C-n> :call <SID>TreeFloat()<CR>

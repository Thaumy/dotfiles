require 'keymap.disabled'
require 'keymap.indent'
require 'keymap.buf_history'
require 'keymap.cycle_wins'
require 'keymap.binary_jump'
require 'keymap.visual_block'
require 'keymap.blame_line'
require 'keymap.recording'
require 'keymap.macro_expand'

local k = require 'infra.key'
local lib = LIBNVIMCFG
local vim_bo = vim.bo
local vim_fn = vim.fn
local vim_api = vim.api
local vim_lsp = vim.lsp
local vim_keymap = vim.keymap

local map = k.map
local map_cmd = k.map_cmd

-- zz with horizontal relocation and blank line control
map('n', 'zz', function()
  local total_lines = vim_api.nvim_buf_line_count(0)
  local view = vim_fn.winsaveview()
  local win_height = vim_api.nvim_win_get_height(0)
  local target_line = math.floor(win_height * 0.4)

  local blank_lines = view.topline + win_height - 1 - total_lines
  local scroll = view.lnum - view.topline - target_line

  -- allow up to 3 blank lines due to scrolling
  if blank_lines + scroll > 3 then
    view.topline = view.topline + 3 - blank_lines
    vim.notify 'EOF reached'
  else
    view.topline = view.topline + scroll
  end

  view.leftcol = 0
  vim_fn.winrestview(view)
end)

map('n', 'zj', function()
  local win = vim_api.nvim_get_current_win()
  local win_width = vim_api.nvim_win_get_width(win)
  local win_textoff = vim.fn.getwininfo(win)[1].textoff
  local win_text_area_width = win_width - win_textoff
  local curr_line = vim_api.nvim_get_current_line()
  if vim_api.nvim_strwidth(curr_line) < win_text_area_width then return end

  local view = vim_fn.winsaveview()

  local leftcol = view.col - math.floor(win_text_area_width / 2)
  if leftcol > 0 then
    view.leftcol = leftcol
  else
    view.leftcol = 0
  end

  vim_fn.winrestview(view)
end)

-- remap `textDocument/selectionRange`
vim_keymap.del('x', 'in')
map('x', '1', function()
  vim_lsp.buf.selection_range(1)
end)
vim_keymap.del('x', 'an')
map('x', '2', function()
  vim_lsp.buf.selection_range(-1)
end)

map('x', 'y', function()
  local from = vim_fn.getpos 'v'
  local to = vim_fn.getpos '.'
  local mode = vim_api.nvim_get_mode().mode

  local selected = vim_fn.getregion(from, to, { type = mode })
  local text = table.concat(selected, '\n')

  if mode == 'v' or mode == '\22' then
    -- visual or visual block
    local line = vim_api.nvim_get_current_line()
    -- if the last line break is selected
    if to[3] - 1 == #line then
      text = text .. '\n'
    end
  end

  vim_fn.setreg('+', text, mode)

  -- feed <Esc> to exit
  vim_api.nvim_input '\27'
end)

-- mouse yank/paste
map('n', '<RightMouse>', 'p', true)
map('x', '<RightMouse>', 'y', true)
map('x', '<M-RightMouse>', 'p', true)
map('x', '<MiddleMouse>', 'd', true)
map('i', '<RightMouse>', '<C-r>+', true)

-- case switching
map('x', 'uj', 'u')
map('x', 'uk', 'U')

local function buf_switch_and_delete()
  local win = vim_api.nvim_get_current_win()
  local curr_buf = vim_api.nvim_get_current_buf()

  local buf = 0

  local bh = BUF_HISTORY[win]
  if bh ~= nil then
    buf = lib.buf_history_cursor(bh)
    if buf == 0 and vim_api.nvim_buf_get_name(curr_buf) == '' then
      vim.print 'no buffers left'
      return
    end

    lib.buf_history_del(bh, curr_buf)

    while true do
      buf = lib.buf_history_cursor(bh)

      if buf == 0 or vim_api.nvim_buf_is_valid(buf) then
        break
      else
        lib.buf_history_invalid(bh, buf)
      end
    end

    NAVI_BY_MOTION = true
  end

  if buf == 0 then
    buf = vim_api.nvim_create_buf(true, false)

    -- If this unnamed buffer is renamed, it will be deleted and all relevant
    -- autocmd bindings will be removed, even if Neovim reuses the buffer ID.
    -- So there's no need to clear this autocmd after renaming.
    vim_api.nvim_create_autocmd({ 'BufHidden' }, {
      once = true,
      buffer = buf,
      callback = function()
        vim.schedule(function()
          vim_api.nvim_buf_delete(buf, {})
        end)
      end,
    })
  end

  vim_api.nvim_win_set_buf(win, buf)
end

-- buf
map({ 'n', 'x' }, 'ww', function()
  if vim_bo.buftype ~= '' then
    vim.print 'can not write special buffer'
    return
  end
  if vim_api.nvim_buf_get_name(0) == '' then
    vim.print 'no filename, can not write'
    return
  end

  vim.cmd 'w'
end)
map_cmd({ 'n', 'x' }, 'wa', 'wa')
map({ 'n', 'x' }, 'ws', function()
  vim.cmd 'wa'
  vim.cmd 'qa'
end)
map({ 'n', 'x' }, 'eq', function()
  local ft = vim_bo.ft
  if ft == 'neo-tree' then return end
  if
      vim_bo.bt == '' or
      ft == 'buildlog' or
      ft == 'ccapture'
  then
    buf_switch_and_delete()
  else
    vim.cmd 'q'
  end
end)
map_cmd({ 'n', 'x' }, 'qa', 'qa!')
map({ 'n', 'x' }, 'wq', function()
  if vim_bo.buftype ~= '' then
    vim.print 'can not write special buffer'
    return
  end
  if vim_api.nvim_buf_get_name(0) == '' then
    vim.print 'no filename, can not write'
    return
  end

  vim.cmd 'w'
  buf_switch_and_delete()
end)

-- clear search hl
map_cmd('n', '<C-n>', 'noh')

-- visual-block front/back insert
map('x', 'i', function()
  if vim_api.nvim_get_mode().mode == '\22' then
    vim_api.nvim_feedkeys('I', 'n', false)
  end
end)
map('x', 'a', function()
  if vim_api.nvim_get_mode().mode == '\22' then
    vim_api.nvim_feedkeys('A', 'n', false)
  end
end)

-- toggle wrap line
map('n', 'wr', function()
  vim.wo.wrap = not vim.wo.wrap
end)

-- focus on quickfix list
map('n', 'cc', function()
  if #vim_fn.getqflist() == 0 then
    vim.cmd 'bo cclose'
    vim.print 'qf list is empty'
  else
    vim.cmd 'bo copen'
  end
end)

-- close quickfix list
map('n', 'cq', function()
  vim.cmd 'bo cclose'
end)

-- delete quickfix row
vim_api.nvim_create_autocmd('FileType', {
  pattern = 'qf',
  callback = function()
    vim_keymap.set('n', 'dd', function()
        local lines = vim_fn.getqflist()
        local row = vim_api.nvim_win_get_cursor(0)[1]
        table.remove(lines, row)
        vim_fn.setqflist(lines, 'r')

        -- cursor relocation
        local max_row = #lines
        if row < max_row then
          vim_api.nvim_win_set_cursor(0, { row, 0 })
        elseif max_row ~= 0 then
          vim_api.nvim_win_set_cursor(0, { max_row, 0 })
        else
          vim.cmd 'q' -- quit if empty
        end
      end,
      { buffer = true }
    )
    vim_keymap.set('x', 'd', function()
        local from = (vim_fn.getpos 'v')[2]
        local to = (vim_fn.getpos '.')[2]

        local lines = vim_fn.getqflist()
        local len = #lines
        local new_len = len - (math.abs(to - from) + 1)

        local tail_start = math.max(from, to) + 1
        local tail_new_start = math.min(from, to)
        table.move(lines, tail_start, len, tail_new_start, lines)
        for i = new_len + 1, len do lines[i] = nil end
        vim_fn.setqflist(lines, 'r')

        -- feed <Esc> to exit visual mode
        vim_api.nvim_input '\27'

        -- cursor relocation
        local max_row = new_len
        if from < max_row then
          vim_api.nvim_win_set_cursor(0, { from, 0 })
        elseif max_row ~= 0 then
          vim_api.nvim_win_set_cursor(0, { max_row, 0 })
        else
          vim.cmd 'q' -- quit if empty
        end
      end,
      { buffer = true }
    )
  end,
})

-- win nav
map('n', 'wh', '<C-w>h')
map('n', 'wj', '<C-w>j')
map('n', 'wk', '<C-w>k')
map('n', 'wl', '<C-w>l')

-- redo
map('n', 'U', '<C-R>')

-- go bottom
map({ 'n', 'x' }, 'ff', 'G')
-- go prev/next position
map('n', 'cp', function()
  if vim_bo.bt ~= '' then return end
  vim.cmd 'sil! exe "norm! \15"' -- <C-o>
end)
map('n', 'cn', function()
  if vim_bo.bt ~= '' then return end
  vim.cmd 'normal! 1\t' -- <C-i>
end)

-- select line/col/all
map('n', 'v<Space>', 'V')
map('n', 'vv', '<C-v>')
map('n', 'va', 'ggVG', true)

-- select/replace word
map('n', 'vw', 'viw')
map('n', 'cw', 'ciw')

-- scroll L/R
map('n', 'H', '10zh', true)
map('n', 'L', '10zl', true)

local function prefix_spaces_len(line)
  local spaces = 0
  for i = 1, #line do
    if line:byte(i) == 32 then
      spaces = spaces + 1
    else
      break
    end
  end
  return spaces
end

-- go line head/end
map({ 'n', 'x' }, 'qh', function()
  local line = vim_api.nvim_get_current_line()
  local spaces = prefix_spaces_len(line)

  local pos = vim_api.nvim_win_get_cursor(0)
  if spaces < pos[2] then
    pos[2] = spaces
  else
    pos[2] = 0
  end
  vim_api.nvim_win_set_cursor(0, pos)
end)
map({ 'n', 'x' }, 'ql', function()
  local line = vim_api.nvim_get_current_line()

  local line_len = #line
  if line_len == 0 then return end

  local spaces = prefix_spaces_len(line)

  local pos = vim_api.nvim_win_get_cursor(0)
  if spaces > pos[2] then
    pos[2] = spaces
  else
    pos[2] = line_len - 1
  end
  vim_api.nvim_win_set_cursor(0, pos)
end)
map({ 'n', 'x' }, 'qe', function()
  local line = vim_api.nvim_get_current_line()

  local line_len = #line
  if line_len == 0 then return end

  local pos = vim_api.nvim_win_get_cursor(0)
  pos[2] = line_len - 1
  vim_api.nvim_win_set_cursor(0, pos)
end)

-- quick word L/R
map({ 'n', 'x' }, '<M-h>', '<S-Left>')
map({ 'n', 'x' }, '<M-l>', '<S-Right>')

-- quick up/down
map({ 'n', 'x' }, '<C-k>', '6k', true)
map({ 'n', 'x' }, '<C-j>', '6j', true)

map({ 'n', 'x' }, 'rp', function()
  local curr_buf_ft = vim_api.nvim_get_option_value('ft', { buf = 0 })
  if curr_buf_ft == 'qf' then
    vim_api.nvim_feedkeys(':cdo s/', 'n', false)
    return
  end

  local mode = vim_api.nvim_get_mode().mode
  if mode == 'n' then
    vim_api.nvim_feedkeys(':%s/', 'n', false)
  elseif
      mode == 'v' or -- by char
      mode == 'V' or -- by line
      mode == '\22'  -- by block
  then
    vim_api.nvim_feedkeys([[:s/\%V]], 'n', false)
  end
end)

-- yank abs path of current buf
map('n', 'yp', function()
  vim_fn.setreg('+', vim_api.nvim_buf_get_name(0))
end)

-- yank abs path of current buf, with :line:col suffix
map('n', 'yl', function()
  local path = vim_api.nvim_buf_get_name(0)
  local pos = vim_api.nvim_win_get_cursor(0)
  vim_fn.setreg('+', string.format('%s:%d:%d', path, pos[1], pos[2]))
end)

-- docs preview
map('n', '<C-p>', function()
  if vim_bo.ft == 'markdown' then
    vim.cmd 'MarkdownPreview'
    return
  end
end)

-- refresh buf
map({ 'n', 'x' }, 'rr', function()
  if vim_api.nvim_buf_get_name(0) == '' then
    vim.print 'no filename, can not refresh'
    return
  end
  vim.cmd 'e'
end)

-- yank whole buf
map_cmd('n', 'ya', '%y+')

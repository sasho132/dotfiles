local config = {
  show_block = true, -- coloured mode block at the start of the statusline
  block_full = true, -- stretch the block over the whole mode name
  show_lsp = true,
  show_git = true,
  show_search = true,
  show_icon = true,
}

-- Highlights --------------------------------------------------------------

-- Each mode takes its accent from the foreground of the first standard group
-- the active colorscheme defines, so the statusline follows any theme
local mode_accents = {
  StatusLineNormal = { 'String', 'DiagnosticOk' },
  StatusLineInsert = { 'Function', 'DiagnosticInfo' },
  StatusLineVisual = { 'Statement', 'Keyword' },
  StatusLineReplace = { 'DiagnosticError', 'ErrorMsg' },
  StatusLineCommand = { 'DiagnosticWarn', 'WarningMsg' },
  StatusLineTerminal = { 'DiagnosticHint', 'Operator' },
  StatusLineOther = { 'Comment' },
}

local function get_color(groups, attr)
  for _, name in ipairs(groups) do
    local color = vim.api.nvim_get_hl(0, { name = name, link = false })[attr]
    if color then
      return color
    end
  end
end

--- Black or white, whichever reads better on `color`
local function contrast(color)
  local r = math.floor(color / 0x10000) % 0x100
  local g = math.floor(color / 0x100) % 0x100
  local b = color % 0x100
  return (0.299 * r + 0.587 * g + 0.114 * b) > 140 and 0x000000 or 0xffffff
end

local function set_highlights()
  -- Text on the accent: the theme's background when it has one (it may be
  -- transparent), otherwise a contrasting black/white
  local text = get_color({ 'Normal', 'StatusLine' }, 'bg')
  for group, sources in pairs(mode_accents) do
    local accent = get_color(sources, 'fg')
    if accent then
      vim.api.nvim_set_hl(0, group, { fg = text or contrast(accent), bg = accent, bold = true })
    else
      vim.api.nvim_set_hl(0, group, { link = 'StatusLine' })
    end
  end
end

set_highlights()

local augroup = vim.api.nvim_create_augroup('custom_statusline', { clear = true })

-- `:colorscheme` runs `:hi clear`, which drops the groups above
vim.api.nvim_create_autocmd('ColorScheme', { group = augroup, callback = set_highlights })

-- These don't always trigger a statusline redraw on their own
vim.api.nvim_create_autocmd({ 'DiagnosticChanged', 'ModeChanged' }, {
  group = augroup,
  command = 'redrawstatus',
})
vim.api.nvim_create_autocmd('User', {
  group = augroup,
  pattern = 'GitSignsUpdate',
  command = 'redrawstatus',
})

-- Helpers -----------------------------------------------------------------

--- Escape `%` so dynamic text isn't parsed as a statusline item
local function escape(str)
  return (str:gsub('%%', '%%%%'))
end

local function hl(group, text)
  return ('%%#%s#%s'):format(group, text)
end

-- Sections ----------------------------------------------------------------

local modes = {
  n = { 'NORMAL', 'StatusLineNormal' },
  no = { 'O-PENDING', 'StatusLineNormal' },
  i = { 'INSERT', 'StatusLineInsert' },
  v = { 'VISUAL', 'StatusLineVisual' },
  V = { 'V-LINE', 'StatusLineVisual' },
  ['\22'] = { 'V-BLOCK', 'StatusLineVisual' }, -- <C-v>
  s = { 'SELECT', 'StatusLineVisual' },
  S = { 'S-LINE', 'StatusLineVisual' },
  ['\19'] = { 'S-BLOCK', 'StatusLineVisual' }, -- <C-s>
  R = { 'REPLACE', 'StatusLineReplace' },
  Rv = { 'V-REPLACE', 'StatusLineReplace' },
  c = { 'COMMAND', 'StatusLineCommand' },
  r = { 'PROMPT', 'StatusLineCommand' },
  ['!'] = { 'SHELL', 'StatusLineTerminal' },
  t = { 'TERM', 'StatusLineTerminal' },
}

--- Returns the label and highlight group for the current mode
local function current_mode()
  local m = vim.api.nvim_get_mode().mode
  -- Exact match first (e.g. `no`, `Rv`), then fall back to the base mode
  -- so variants like `nt`, `niI`, `ic`, `cv` resolve sensibly
  local entry = modes[m] or modes[m:sub(1, 2)] or modes[m:sub(1, 1)]
  return entry or { m, 'StatusLineOther' }
end

local function mode_section(mode)
  local label = ' ' .. mode[1] .. ' '
  if not config.show_block then
    return label
  end
  if config.block_full then
    return hl(mode[2], label) .. '%#StatusLine#'
  end
  return hl(mode[2], ' ') .. hl('StatusLine', label)
end

local mini_icons
local function file_icon(buf)
  if not mini_icons then
    local ok, mod = pcall(require, 'mini.icons')
    if not ok then
      return ''
    end
    mini_icons = mod
  end

  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ':t')
  local ok, icon, icon_hl
  if name ~= '' then
    ok, icon, icon_hl = pcall(mini_icons.get, 'file', name)
  else
    ok, icon, icon_hl = pcall(mini_icons.get, 'filetype', vim.bo[buf].filetype)
  end
  if not ok or not icon then
    return ''
  end
  return hl(icon_hl, icon) .. '%#StatusLine#'
end

local function file_type(buf)
  local ft = vim.bo[buf].filetype
  return ft ~= '' and ft or '[No Type]'
end

local progress_icons = {
  '\u{f0a9e}',
  '\u{f0a9f}',
  '\u{f0aa0}',
  '\u{f0aa1}',
  '\u{f0aa2}',
  '\u{f0aa3}',
  '\u{f0aa4}',
  '\u{f0aa5}',
}

local function progress(win)
  local line = vim.api.nvim_win_get_cursor(win)[1]
  local total = vim.api.nvim_buf_line_count(vim.api.nvim_win_get_buf(win))
  local idx = math.ceil(line / total * #progress_icons)
  return progress_icons[math.max(1, math.min(idx, #progress_icons))]
end

local function search_count()
  if vim.v.hlsearch == 0 then
    return ''
  end

  local ok, count = pcall(vim.fn.searchcount, { recompute = true, maxcount = 99 })
  if not ok or count.current == nil or count.total == 0 then
    return ''
  end

  if count.incomplete == 1 then
    return '?/?'
  end

  local total = count.total > count.maxcount and ('>%d'):format(count.maxcount) or count.total
  return ('%s/%s'):format(count.current, total)
end

local severities = {
  { vim.diagnostic.severity.ERROR, '\u{ea87}', 'DiagnosticSignError' },
  { vim.diagnostic.severity.WARN, '\u{ea6c}', 'DiagnosticSignWarn' },
  { vim.diagnostic.severity.INFO, '\u{ea74}', 'DiagnosticSignInfo' },
  { vim.diagnostic.severity.HINT, '\u{f400}', 'DiagnosticSignHint' },
}

local function diagnostics(buf)
  local counts = vim.diagnostic.count(buf)
  local out = {}
  for _, s in ipairs(severities) do
    local n = counts[s[1]]
    if n and n > 0 then
      out[#out + 1] = hl(s[3], ('%s %d'):format(s[2], n))
    end
  end
  if #out == 0 then
    return ''
  end
  return table.concat(out, ' ') .. '%#StatusLine#'
end

local function git_status(buf)
  local gsd = vim.b[buf].gitsigns_status_dict
  if not gsd or not gsd.head or gsd.head == '' then
    return ''
  end

  local out = { '\u{e725} ' .. escape(gsd.head) }
  if (gsd.added or 0) > 0 then
    out[#out + 1] = hl('GitSignsAdd', '+' .. gsd.added)
  end
  if (gsd.changed or 0) > 0 then
    out[#out + 1] = hl('GitSignsChange', '~' .. gsd.changed)
  end
  if (gsd.removed or 0) > 0 then
    out[#out + 1] = hl('GitSignsDelete', '-' .. gsd.removed)
  end
  return table.concat(out, ' ') .. '%#StatusLine#'
end

-- Statusline --------------------------------------------------------------

local function non_empty(parts)
  return vim.tbl_filter(function(s)
    return s ~= ''
  end, parts)
end

function _G.custom_statusline()
  local win = vim.g.statusline_winid
  local buf = vim.api.nvim_win_get_buf(win)

  -- Inactive windows: just the file name, in StatusLineNC colours
  if win ~= vim.api.nvim_get_current_win() then
    return ' %<%f %m%r'
  end

  local mode = current_mode()
  local icon = config.show_icon and file_icon(buf) or ''

  local right = non_empty {
    config.show_git and git_status(buf) or '',
    config.show_search and search_count() or '',
    config.show_lsp and diagnostics(buf) or '',
    (icon ~= '' and icon .. ' ' or '') .. file_type(buf),
    '%3l:%-2c',
    progress(win),
  }

  return table.concat {
    mode_section(mode),
    ' %<%f %m%r',
    '%=',
    table.concat(right, '  '),
    ' ',
  }
end

vim.o.statusline = '%!v:lua.custom_statusline()'

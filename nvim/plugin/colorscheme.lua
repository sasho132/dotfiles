vim.pack.add {
  'https://github.com/catppuccin/nvim.git',
  'https://github.com/folke/tokyonight.nvim.git',
}

require('catppuccin').setup {
  flavour = 'mocha',
  float = {
    transparent = true, -- enable transparent floating windows
    solid = false, -- use solid styling for floating windows, see |winborder|
  },
  transparent_background = true,
  no_italic = true,
  default_integrations = true,
  integrations = {
    fzf = true,
    gitsigns = true,
    treesitter = true,
    notify = true,
    mason = true,
    blink_cmp = {
      style = 'bordered',
    },
    blink_indent = true,
    mini = {
      enabled = true,
      indentscope_color = '',
    },
  },
  custom_highlights = {
    StatusLine = { fg = '#cdd6f4', bg = '#1e1e2e' },
    StatusLineNC = { fg = '#45475a', bg = '#1e1e2e' },
    LazyNormal = { fg = '#cdd6f4', bg = 'none' },
    fzf = { fg = '#cdd6f4', bg = 'none' },
    Blink = { fg = '#e0def4', bg = 'none' },
    MasonNormal = { fg = '#cdd6f4', bg = 'none' },
  },
}

require('tokyonight').setup {
  style = 'night',
}

--vim.cmd.colorscheme('catppuccin')
vim.cmd.colorscheme 'tokyonight'

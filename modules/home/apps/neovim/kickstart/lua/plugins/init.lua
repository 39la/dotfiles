return {
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'master',
    dependencies = {
      'nvim-treesitter/nvim-treesitter-context',
      'nvim-treesitter/nvim-treesitter-textobjects',
      'JoosepAlviste/nvim-ts-context-commentstring',
    },
    build = ':TSUpdate',
    config = function()
      require('nvim-treesitter.configs').setup {
        ensure_installed = {
          'bash',
          'c',
          'diff',
          'html',
          'javascript',
          'json',
          'lua',
          'markdown',
          'markdown_inline',
          'nix',
          'python',
          'query',
          'toml',
          'typescript',
          'vim',
          'vimdoc',
          'yaml',
        },
        highlight = { enable = true },
        indent = { enable = true },
      }
      require('config.plugins.treesitter')
    end,
  },
  {
    'hrsh7th/nvim-cmp',
    dependencies = {
      'L3MON4D3/LuaSnip',
      'onsails/lspkind.nvim',
      'saadparwaiz1/cmp_luasnip',
      'hrsh7th/cmp-nvim-lsp',
      'hrsh7th/cmp-nvim-lsp-signature-help',
      'hrsh7th/cmp-buffer',
      'hrsh7th/cmp-path',
      'hrsh7th/cmp-nvim-lua',
      'hrsh7th/cmp-cmdline',
      'dmitmel/cmp-cmdline-history',
    },
    config = function()
      require('config.plugins.completion')
    end,
  },
  {
    'sindrets/diffview.nvim',
    dependencies = { 'nvim-lua/plenary.nvim' },
    config = function()
      require('config.plugins.diffview')
    end,
  },
  {
    'NeogitOrg/neogit',
    dependencies = { 'nvim-lua/plenary.nvim', 'sindrets/diffview.nvim' },
    config = function()
      require('config.plugins.neogit')
    end,
  },
  {
    'lewis6991/gitsigns.nvim',
    config = function()
      require('config.plugins.gitsigns')
    end,
  },
  'tpope/vim-fugitive',
  {
    'nvim-telescope/telescope.nvim',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-tree/nvim-web-devicons',
      'nvim-telescope/telescope-fzy-native.nvim',
      'kkharji/sqlite.lua',
    },
    config = function()
      require('config.plugins.telescope')
    end,
  },
  {
    'nvim-telescope/telescope-fzy-native.nvim',
    build = 'make',
  },
  {
    'nvim-lualine/lualine.nvim',
    dependencies = { 'nvim-tree/nvim-web-devicons', 'SmiteshP/nvim-navic' },
    config = function()
      require('config.plugins.lualine')
    end,
  },
  {
    'luukvbaal/statuscol.nvim',
    config = function()
      require('config.plugins.statuscol')
    end,
  },
  'tpope/vim-unimpaired',
  {
    'jinh0/eyeliner.nvim',
    config = function()
      require('config.plugins.eyeliner')
    end,
  },
  {
    'kylechui/nvim-surround',
    version = '*',
    config = function()
      require('config.plugins.surround')
    end,
  },
  'nvim-treesitter/nvim-treesitter-textobjects',
  'JoosepAlviste/nvim-ts-context-commentstring',
  'samjwill/nvim-unception',
  'tpope/vim-repeat',
  {
    'nvim-tree/nvim-web-devicons',
    opts = {},
  },
  {
    'folke/which-key.nvim',
    config = function()
      require('config.plugins.which-key')
    end,
  },
}

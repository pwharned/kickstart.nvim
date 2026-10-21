return {
  {
    'dnlhc/glance.nvim',
    config = function()
      require('glance').setup()
    end,
  },
  { 'scalameta/nvim-metals' },
  { 'nvim-neotest/nvim-nio' },
  { 'mfussenegger/nvim-dap' },
  { 'rcarriga/nvim-dap-ui', dependencies = { 'mfussenegger/nvim-dap' } },
  {
    'lervag/vimtex',
    lazy = false,
    init = function()
      vim.g.vimtex_view_method = 'zathura'
    end,
  },
  { 'Tetralux/odin.vim' },
  { 'nvim-tree/nvim-tree.lua' },
  { 'akinsho/toggleterm.nvim', version = '*' },
  {
    'olimorris/codecompanion.nvim',
    dependencies = {
      'nvim-lua/plenary.nvim',
      'nvim-treesitter/nvim-treesitter',
    },
    cmd = {
      'CodeCompanion',
      'CodeCompanionChat',
      'CodeCompanionActions',
      'CodeCompanionToggle',
    },
    keys = {
      { '<leader>ac', desc = 'AI: Toggle chat' },
      { '<leader>af', desc = 'AI: Chat with current file' },
      { '<leader>ai', desc = 'AI: Actions picker' },
      { '<leader>ae', desc = 'AI: Explain selection', mode = 'v' },
      { '<leader>ar', desc = 'AI: Review selection', mode = 'v' },
      { '<leader>as', desc = 'AI: Summarise selection', mode = 'v' },
    },
  },
  {
    'nickjvandyke/opencode.nvim',
    config = function()
      vim.g.opencode_opts = {}

      vim.keymap.set({ 'n', 'x' }, '<leader>oa', function()
        require('opencode').ask '@this: '
      end, { desc = 'OpenCode: Ask' })

      vim.keymap.set({ 'n', 'x' }, '<leader>os', function()
        require('opencode').select()
      end, { desc = 'OpenCode: Select action' })

      vim.keymap.set({ 'n', 'x' }, '<leader>oo', function()
        return require('opencode').operator '@this'
      end, { desc = 'OpenCode: Send range', expr = true })

      vim.keymap.set('n', '<leader>ool', function()
        return require('opencode').operator('@this') .. '_'
      end, { desc = 'OpenCode: Send line', expr = true })
    end,
  },
}

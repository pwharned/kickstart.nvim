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
      require('custom.lang.latex').vimtex_init()
    end,
  },
  { 'Tetralux/odin.vim' },
  { 'nvim-tree/nvim-tree.lua' },
  { 'akinsho/toggleterm.nvim', version = '*' },
  {
    'folke/snacks.nvim',
    priority = 1000,
    lazy = false,
    opts = {
      input = { enabled = true },
      picker = { enabled = true },
      terminal = {},
    },
  },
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
    branch = 'main',
    dependencies = { 'folke/snacks.nvim' },
    config = function()
      local command = 'opencode'
      local terminal = require 'snacks.terminal'
      local terminal_options = {
        cwd = vim.fn.getcwd(),
        win = {
          position = 'float',
          backdrop = false,
          border = 'rounded',
          enter = true,
          fixbuf = true,
          width = function()
            return math.floor(vim.o.columns / 3)
          end,
          height = function()
            return math.floor((vim.o.lines * 2) / 3)
          end,
          row = 1,
          col = function()
            return vim.o.columns - math.floor(vim.o.columns / 3) - 2
          end,
          keys = {
            term_normal = {
              '<esc>',
              function()
                vim.cmd 'stopinsert'
              end,
              mode = 't',
              desc = 'Leave terminal mode',
            },
          },
        },
      }

      local previous_window

      local function show_opencode()
        local current_window = vim.api.nvim_get_current_win()
        local opencode = terminal.get(command, terminal_options)
        if opencode then
          if current_window ~= opencode.win then
            previous_window = current_window
          end
          opencode:show()
          opencode:focus()
        end
      end

      local function toggle_opencode_focus()
        local current_window = vim.api.nvim_get_current_win()
        local opencode = terminal.get(command, terminal_options)
        if not opencode then
          return
        end

        if current_window ~= opencode.win then
          previous_window = current_window
          opencode:show()
          opencode:focus()
          return
        end

        if previous_window and vim.api.nvim_win_is_valid(previous_window) then
          vim.api.nvim_set_current_win(previous_window)
        else
          vim.cmd 'wincmd p'
        end
      end

      vim.g.opencode_opts = {
        server = {
          start = show_opencode,
        },
      }

      local function toggle_opencode()
        terminal.toggle(command, terminal_options)
      end

      vim.keymap.set({ 'n', 't' }, '<leader>ot', toggle_opencode, {
        desc = 'OpenCode: Toggle floating window',
      })

      vim.keymap.set({ 'n', 't' }, '<leader>of', toggle_opencode_focus, {
        desc = 'OpenCode: Toggle floating window focus',
      })

      local event_group = vim.api.nvim_create_augroup('opencode-terminal', { clear = true })
      vim.api.nvim_create_autocmd('User', {
        group = event_group,
        pattern = 'OpencodeEvent:session.execution.started',
        callback = function()
          show_opencode()
        end,
        desc = 'Show OpenCode while it is responding',
      })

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
        return require('opencode').operator '@this' .. '_'
      end, { desc = 'OpenCode: Send line', expr = true })
    end,
  },
}

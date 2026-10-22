vim.lsp.config('gopls', {
  root_markers = { 'go.work', 'go.mod', '.git' },
  capabilities = require('blink.cmp').get_lsp_capabilities(),
  settings = {
    gopls = {
      analyses = { unusedparams = true },
      staticcheck = true,
    },
  },
})

vim.lsp.enable 'gopls'

vim.api.nvim_create_user_command('GoplsRestart', function()
  for _, client in ipairs(vim.lsp.get_clients { name = 'gopls' }) do
    client:stop(true)
  end
  vim.lsp.enable('gopls', false)
  vim.diagnostic.reset()
  vim.defer_fn(function()
    vim.lsp.enable('gopls', true)
  end, 300)
end, { desc = 'Restart gopls without restarting Neovim', force = true })

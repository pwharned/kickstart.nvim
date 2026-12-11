local M = {}
local format_namespace = vim.api.nvim_create_namespace 'custom-latex-format'

-- Called from the VimTeX plugin spec. VimTeX reads these values while loading,
-- so they must be set in lazy.nvim's init callback rather than in setup().
function M.vimtex_init()
  if vim.fn.executable 'zathura' == 1 then
    vim.g.vimtex_view_method = 'zathura'
  else
    vim.g.vimtex_view_method = 'general'
    vim.g.vimtex_view_general_viewer = 'evince'
  end
  vim.g.vimtex_compiler_method = 'latexmk'
  vim.g.vimtex_compiler_latexmk_engines = {
    _ = '-xelatex',
  }
  vim.g.vimtex_compiler_latexmk = {
    continuous = 1,
    options = {
      '-verbose',
      '-file-line-error',
      '-synctex=1',
      '-interaction=nonstopmode',
    },
  }
  vim.g.vimtex_syntax_enabled = 1
  vim.g.vimtex_syntax_conceal_disable = 1
  vim.g.vimtex_format_enabled = 1
end

local function compile()
  vim.cmd 'write'
  vim.cmd 'VimtexCompile'
end

local function close_viewer(pdf_name)
  for _, process in ipairs(vim.fn.systemlist { 'pgrep', '-af', '^zathura' }) do
    local pid, command = process:match '^(%d+)%s+(.+)$'
    if pid and command and command:find(pdf_name, 1, true) then
      vim.uv.kill(tonumber(pid), 15)
    end
  end
end

local size_viewer

local function open_pdf(pdf)
  close_viewer(vim.fs.basename(pdf))

  vim.defer_fn(function()
    vim.fn.jobstart({ 'zathura', pdf }, {
      detach = true,
      env = { GDK_BACKEND = 'x11' },
    })
    vim.defer_fn(function()
      size_viewer(vim.fs.basename(pdf))
    end, 700)
  end, 200)
end

local function compile_and_view()
  local buffer = vim.api.nvim_get_current_buf()
  local state = vim.b.vimtex
  local pdf = vim.fs.joinpath(state.root, state.name .. '.pdf')

  -- A first build may take long enough that a fixed delay is unreliable.
  -- Open one correctly sized viewer after VimTeX reports success instead.
  vim.api.nvim_create_autocmd('User', {
    pattern = 'VimtexEventCompileSuccess',
    once = true,
    callback = function()
      if vim.api.nvim_buf_is_valid(buffer) then
        open_pdf(pdf)
      end
    end,
  })

  compile()
end

size_viewer = function(pdf_name, attempt)
  attempt = attempt or 1
  local display = vim.fn.systemlist({ 'xdotool', 'getdisplaygeometry' })[1]
  local display_width, display_height = display and display:match '^(%d+)%s+(%d+)$'
  if not display_width or not display_height then
    return
  end

  local windows = vim.fn.systemlist { 'xdotool', 'search', '--name', pdf_name }
  local window = windows[#windows]
  if not window then
    if attempt < 10 then
      vim.defer_fn(function()
        size_viewer(pdf_name, attempt + 1)
      end, 200)
    end
    return
  end

  local width = math.floor(tonumber(display_width) / 3)
  local height = math.floor(tonumber(display_height) * 0.9)
  local x = tonumber(display_width) - width
  local y = math.floor(tonumber(display_height) * 0.05)

  vim.fn.system { 'xdotool', 'windowsize', '--sync', window, tostring(width), tostring(height) }
  vim.fn.system { 'xdotool', 'windowmove', '--sync', window, tostring(x), tostring(y) }
  vim.fn.system { 'xdotool', 'windowactivate', '--sync', window }
end

local function forward_search()
  if vim.fn.executable 'xdotool' == 0 then
    vim.notify('Forward search requires xdotool: sudo dnf install xdotool', vim.log.levels.ERROR)
    return
  end

  -- Force only the SyncTeX viewer process through XWayland so VimTeX can use
  -- xdotool to find, reuse, focus, and position its Zathura window.
  local previous_backend = vim.env.GDK_BACKEND
  vim.env.GDK_BACKEND = 'x11'
  local ok, error_message = pcall(vim.cmd, 'VimtexView')
  vim.env.GDK_BACKEND = previous_backend

  if not ok then
    vim.notify(error_message, vim.log.levels.ERROR)
    return
  end

  local pdf_name = vim.b.vimtex.name
  vim.defer_fn(function()
    size_viewer(pdf_name)
  end, 700)
end

function M.setup()
  vim.lsp.config('texlab', {
    capabilities = require('blink.cmp').get_lsp_capabilities(),
    settings = {
      texlab = {
        build = { onSave = false },
      },
    },
  })
  vim.lsp.enable 'texlab'

  local latex_group = vim.api.nvim_create_augroup('custom-latex', { clear = true })

  vim.api.nvim_create_autocmd('FileType', {
    pattern = { 'tex', 'plaintex' },
    group = latex_group,
    callback = function(event)
      local options = { buffer = event.buf }
      vim.opt_local.spell = true
      vim.opt_local.spelllang = 'en_us'
      vim.opt_local.wrap = true
      vim.opt_local.linebreak = true
      vim.opt_local.textwidth = 88

      vim.api.nvim_clear_autocmds {
        event = 'BufWritePre',
        group = latex_group,
        buffer = event.buf,
      }
      vim.api.nvim_create_autocmd('BufWritePre', {
        group = latex_group,
        buffer = event.buf,
        desc = 'Wrap LaTeX prose before saving',
        callback = function()
          local view = vim.fn.winsaveview()
          local cursor = vim.api.nvim_win_get_cursor(0)
          local cursor_mark = vim.api.nvim_buf_set_extmark(event.buf, format_namespace, cursor[1] - 1, cursor[2], {})
          vim.cmd 'silent keepjumps normal! gggqG'
          local position = vim.api.nvim_buf_get_extmark_by_id(event.buf, format_namespace, cursor_mark, {})
          if #position == 2 then
            view.lnum = position[1] + 1
            view.col = position[2]
          end
          vim.api.nvim_buf_del_extmark(event.buf, format_namespace, cursor_mark)
          vim.fn.winrestview(view)
        end,
      })

      vim.keymap.set('n', '<leader>lc', compile, vim.tbl_extend('force', options, { desc = 'LaTeX: compile continuously' }))
      vim.keymap.set('n', '<leader>lv', compile_and_view, vim.tbl_extend('force', options, { desc = 'LaTeX: compile and view PDF' }))
      vim.keymap.set('n', '<leader>lf', forward_search, vim.tbl_extend('force', options, { desc = 'LaTeX: forward search in PDF' }))
      vim.keymap.set('n', '<leader>le', '<cmd>VimtexErrors<CR>', vim.tbl_extend('force', options, { desc = 'LaTeX: compilation errors' }))
      vim.keymap.set('n', '<leader>lt', '<cmd>VimtexTocToggle<CR>', vim.tbl_extend('force', options, { desc = 'LaTeX: table of contents' }))
    end,
  })
end

return M

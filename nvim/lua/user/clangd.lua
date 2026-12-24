local M = {}

local root_files = {
  '.clangd',
  '.clang-tidy',
  '.clang-format',
  'compile_commands.json',
  'compile_flags.txt',
  'configure.ac',
  'Makefile',
  'CMakeLists.txt',
  'meson.build',
  '.git',
}

local function switch_source_header(bufnr, client)
  local params = vim.lsp.util.make_text_document_params(bufnr)
  client:request('textDocument/switchSourceHeader', params, function(err, result)
    if err then
      vim.notify(tostring(err), vim.log.levels.ERROR)
      return
    end
    if not result or result == '' then
      vim.notify('Corresponding header/source file cannot be determined', vim.log.levels.INFO)
      return
    end
    vim.cmd.edit(vim.uri_to_fname(result))
  end, bufnr)
end

function M.start()
  if vim.fn.executable('clangd') ~= 1 then
    return
  end

  vim.lsp.start {
    name = 'clangd',
    cmd = {
      'clangd',
      '--background-index',
      '--clang-tidy',
      '--header-insertion=iwyu',
      '--completion-style=detailed',
      '--function-arg-placeholders',
      '--fallback-style=llvm',
    },
    root_dir = vim.fs.dirname(vim.fs.find(root_files, { upward = true })[1]),
    capabilities = require('user.lsp').make_client_capabilities(),
    on_attach = function(client, bufnr)
      vim.keymap.set('n', '<leader>ch', function()
        switch_source_header(bufnr, client)
      end, { noremap = true, silent = true, buffer = bufnr, desc = 'LSP: switch [c] source/[h]eader' })
    end,
  }
end

return M

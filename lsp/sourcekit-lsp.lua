return {
  cmd = { 'sourcekit-lsp' },
  filetypes = { 'swift', 'c', 'cpp' },
  root_dir = function(bufnr, on_dir)
    local filename = vim.api.nvim_buf_get_name(bufnr)
    local patterns = { 'buildServer.json', '.bsp', '*.xcodeproj', '*.xcworkspace', 'compile_commands.json', 'Package.swift', '.git' }
    local root = vim.fs.dirname(
      vim.fs.find(patterns, { path = filename, upward = true })[1] or filename
    )
    on_dir(root)
  end,
  capabilities = {
    workspace = {
      didChangeWatchedFiles = {
        dynamicRegistration = true,
      },
    },
    textDocument = {
      diagnostic = {
        dynamicRegistration = true,
        relatedDocumentSupport = true,
      },
    },
  },
}

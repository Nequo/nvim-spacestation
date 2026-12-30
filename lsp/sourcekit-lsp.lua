local root_names = {
  ['buildServer.json'] = true,
  ['.bsp'] = true,
  ['compile_commands.json'] = true,
  ['Package.swift'] = true,
  ['.git'] = true,
}

local function is_root_marker(name)
  return root_names[name] or vim.endswith(name, '.xcodeproj') or vim.endswith(name, '.xcworkspace')
end

return {
  cmd = { 'sourcekit-lsp' },
  filetypes = { 'swift', 'c', 'cpp' },
  root_dir = function(bufnr, on_dir)
    local filename = vim.api.nvim_buf_get_name(bufnr)
    on_dir(vim.fs.root(bufnr, is_root_marker) or vim.fs.dirname(filename))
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

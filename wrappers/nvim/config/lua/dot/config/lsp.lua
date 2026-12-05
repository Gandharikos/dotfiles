-- Nix/Lua servers ship in the wrapper; other tools come from the project environment.
local servers = {
  ansiblels = "ansible-language-server",
  bashls = "bash-language-server",
  clangd = "clangd",
  cmake = "cmake-language-server",
  dockerls = "docker-langserver",
  gopls = "gopls",
  jdtls = "jdtls",
  lua_ls = "lua-language-server",
  marksman = "marksman",
  nixd = "nixd",
  pyright = "pyright-langserver",
  ruff = "ruff",
  rust_analyzer = "rust-analyzer",
  taplo = "taplo",
  texlab = "texlab",
  tinymist = "tinymist",
  zls = "zls",
}

-- These upstream definitions already prefer the workspace's node_modules/.bin.
local project_servers = {
  cssls = "vscode-css-language-server",
  eslint = "vscode-eslint-language-server",
  html = "vscode-html-language-server",
  jsonls = "vscode-json-language-server",
  tailwindcss = "tailwindcss-language-server",
  ts_ls = "typescript-language-server",
  yamlls = "yaml-language-server",
}

vim.lsp.config("nixd", { root_markers = { "flake.nix", ".git" } })
local enabled = {}
for name, cmd in pairs(servers) do
  if vim.fn.executable(cmd) == 1 then
    enabled[#enabled + 1] = name
  end
end
for name, cmd in pairs(project_servers) do
  local server = vim.lsp.config[name]
  vim.lsp.config(name, {
    root_dir = function(buf, on_dir)
      local function available(root)
        if vim.fn.executable(cmd) == 1 or (root and vim.fn.executable(root .. "/node_modules/.bin/" .. cmd) == 1) then
          on_dir(root)
        end
      end
      if type(server.root_dir) == "function" then
        server.root_dir(buf, available)
      else
        available(server.root_dir or (server.root_markers and vim.fs.root(buf, server.root_markers)))
      end
    end,
  })
  enabled[#enabled + 1] = name
end
vim.lsp.enable(enabled)

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("dotvim-lsp", {}),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if client and client:supports_method("textDocument/completion", ev.buf) then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
      vim.keymap.set("i", "<C-Space>", vim.lsp.completion.get, { buffer = ev.buf, desc = "LSP completion" })
    end
    if client and client.name == "clangd" then
      vim.keymap.set("n", "<leader>lh", "<Cmd>LspClangdSwitchSourceHeader<CR>", {
        buffer = ev.buf,
        desc = "Switch source/header",
      })
    end
  end,
})

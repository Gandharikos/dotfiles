-- Nix/Lua servers ship in the wrapper; other tools come from the project environment.
local servers = {
  ansiblels = "ansible-language-server",
  bashls = "bash-language-server",
  clangd = "clangd",
  cmake = "cmake-language-server",
  cssls = "vscode-css-language-server",
  dockerls = "docker-langserver",
  eslint = "vscode-eslint-language-server",
  gopls = "gopls",
  html = "vscode-html-language-server",
  jdtls = "jdtls",
  jsonls = "vscode-json-language-server",
  lua_ls = "lua-language-server",
  marksman = "marksman",
  nixd = "nixd",
  pyright = "pyright-langserver",
  ruff = "ruff",
  rust_analyzer = "rust-analyzer",
  tailwindcss = "tailwindcss-language-server",
  taplo = "taplo",
  texlab = "texlab",
  tinymist = "tinymist",
  ts_ls = "typescript-language-server",
  yamlls = "yaml-language-server",
  zls = "zls",
}

vim.lsp.config("nixd", { root_markers = { "flake.nix", ".git" } })
local enabled = {}
for name, cmd in pairs(servers) do
  if vim.fn.executable(cmd) == 1 then
    enabled[#enabled + 1] = name
  end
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

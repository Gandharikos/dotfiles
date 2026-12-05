local group = vim.api.nvim_create_augroup("dotvim-editor", {})
local map = vim.keymap.set
local foldexpr = "v:lua.vim.treesitter.foldexpr()"

vim.treesitter.language.register("bash", "sh")
vim.treesitter.language.register("javascript", "javascriptreact")
vim.treesitter.language.register("json5", "jsonc")
vim.treesitter.language.register("latex", "tex")
vim.treesitter.language.register("tsx", "typescriptreact")

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  callback = function(ev)
    local buf = ev.buf
    local windows = vim.fn.win_findbuf(buf)
    vim.treesitter.stop(buf)
    for _, win in ipairs(windows) do
      local opts = vim.wo[win][0]
      if opts.foldexpr == foldexpr then
        opts.foldexpr = "0"
        if opts.foldmethod == "expr" then
          opts.foldmethod = "manual"
        end
      end
    end
    if vim.bo[buf].buftype ~= "" then
      return
    end
    -- Avoid parsing large or minified files; ordinary ftplugins still work.
    local lines = vim.api.nvim_buf_line_count(buf)
    if lines > 20000 or vim.api.nvim_buf_get_offset(buf, lines) > 1024 * 1024 then
      return
    end
    local lang = vim.treesitter.language.get_lang(ev.match)
    if not lang or not vim.treesitter.language.add(lang) or not vim.treesitter.query.get(lang, "highlights") then
      return
    end
    vim.treesitter.start(buf, lang)
    if vim.treesitter.query.get(lang, "folds") then
      for _, win in ipairs(windows) do
        local opts = vim.wo[win][0]
        if not opts.diff then
          opts.foldexpr = foldexpr
          opts.foldmethod = "expr"
          opts.foldlevel = 99
        end
      end
    end
  end,
})

vim.hl.priorities.semantic_tokens = 95 -- Prefer Tree-sitter where both provide a highlight.
vim.diagnostic.config({ severity_sort = true, virtual_text = { spacing = 2, source = "if_many" } })

map("i", "<CR>", function()
  if vim.fn.complete_info({ "selected" }).selected >= 0 then
    return "<C-y>"
  end
  return require("mini.pairs").cr()
end, { expr = true, desc = "Confirm selected completion or insert newline" })
for key, direction in pairs({ ["<Tab>"] = 1, ["<S-Tab>"] = -1 }) do
  map({ "i", "s" }, key, function()
    if vim.snippet.active({ direction = direction }) then
      return direction == 1 and "<Cmd>lua vim.snippet.jump(1)<CR>" or "<Cmd>lua vim.snippet.jump(-1)<CR>"
    end
    if vim.fn.pumvisible() == 1 then
      return direction == 1 and "<C-n>" or "<C-p>"
    end
    return key
  end, { expr = true, desc = "Navigate snippet or completion" })
end

map("i", "<C-j>", function()
  require("dot.util.snippets")()
end, { desc = "Insert local snippet" })

map("n", "<Esc>", "<Cmd>nohlsearch<CR>", { desc = "Clear search highlight" })
map("n", "<leader>e", "<Cmd>edit .<CR>", { desc = "Browse current directory" })
map("n", "<leader>q", "<Cmd>copen<CR>", { desc = "Open quickfix" })
map("n", "<leader>ld", vim.diagnostic.open_float, { desc = "Show line diagnostics" })
map("n", "<leader>lq", vim.diagnostic.setqflist, { desc = "Send diagnostics to quickfix" })
map("n", "<leader>ls", vim.lsp.buf.document_symbol, { desc = "List document symbols" })
vim.api.nvim_create_user_command("Undotree", function()
  vim.api.nvim_del_user_command("Undotree")
  vim.cmd.packadd("nvim.undotree")
  vim.cmd.Undotree()
end, { desc = "Browse undo history" })

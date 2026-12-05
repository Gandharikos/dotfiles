local map = vim.keymap.set
local group = vim.api.nvim_create_augroup("dotvim-plugins", {})

local function picker()
  vim.cmd.packadd("fzf-lua")
  local fzf = require("fzf-lua")
  fzf.setup({
    defaults = { file_icons = false },
    files = { cwd_prompt = false, hidden = true },
    grep = { hidden = true },
  })
  return fzf
end
local fzf = nil
for lhs, spec in pairs({
  ["<leader>ff"] = { "files", "Find files" },
  ["<leader>fg"] = { "live_grep", "Search contents" },
  ["<leader>fb"] = { "buffers", "Find buffers" },
  ["<leader>fr"] = { "oldfiles", "Recent files" },
  ["<leader>fh"] = { "helptags", "Search help" },
  ["<leader>gs"] = { "git_status", "Git status" },
}) do
  map("n", lhs, function()
    fzf = fzf or picker()
    fzf[spec[1]]()
  end, { desc = spec[2] })
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
  group = group,
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" or not vim.fs.root(ev.buf, ".git") then
      return
    end
    vim.cmd.packadd("gitsigns.nvim")
    local gs = require("gitsigns")
    gs.setup({
      on_attach = function(buf)
        local function gitmap(key, action, desc)
          map("n", key, action, { buffer = buf, desc = desc })
        end
        gitmap("]h", function()
          gs.nav_hunk("next")
        end, "Next Git hunk")
        gitmap("[h", function()
          gs.nav_hunk("prev")
        end, "Previous Git hunk")
        gitmap("<leader>gp", gs.preview_hunk, "Preview hunk")
        gitmap("<leader>ga", gs.stage_hunk, "Stage hunk")
        gitmap("<leader>gr", gs.reset_hunk, "Reset hunk")
        gitmap("<leader>gb", gs.blame_line, "Git blame line")
      end,
    })
    return true
  end,
})

require("mini.surround").setup()
-- Keep nightly's node and whole-buffer/line selections.
require("mini.ai").setup({ mappings = { around_next = "", inside_next = "", around_last = "", inside_last = "" } })
vim.api.nvim_create_autocmd("InsertEnter", {
  group = group,
  once = true,
  callback = function()
    require("mini.pairs").setup()
  end,
})

vim.api.nvim_create_user_command("Format", function()
  if not package.loaded.conform then
    vim.cmd.packadd("conform.nvim")
    local prettier = { "prettier" }
    require("conform").setup({
      formatters_by_ft = {
        lua = { "stylua" },
        nix = { "nixfmt" },
        python = { "ruff_format" },
        go = { "gofmt" },
        rust = { "rustfmt" },
        javascript = prettier,
        javascriptreact = prettier,
        typescript = prettier,
        typescriptreact = prettier,
        css = prettier,
        html = prettier,
        json = prettier,
        jsonc = prettier,
        markdown = prettier,
        yaml = prettier,
      },
    })
  end
  require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer" })
map("n", "<leader>lf", "<Cmd>Format<CR>", { desc = "Format buffer" })

for lhs, spec in pairs({
  ["<F5>"] = { "continue", "Debug: start or continue" },
  ["<F10>"] = { "step_over", "Debug: step over" },
  ["<F11>"] = { "step_into", "Debug: step into" },
  ["<S-F11>"] = { "step_out", "Debug: step out" },
  ["<leader>db"] = { "toggle_breakpoint", "Debug: toggle breakpoint" },
  ["<leader>dq"] = { "terminate", "Debug: terminate" },
}) do
  map("n", lhs, function()
    require("dot.plugins.dap")[spec[1]]()
  end, { desc = spec[2] })
end
map("n", "<leader>dr", function()
  require("dot.plugins.dap").repl.toggle()
end, { desc = "Debug: toggle REPL" })

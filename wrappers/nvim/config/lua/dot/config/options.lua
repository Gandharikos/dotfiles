-- Basic options
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.title = true
vim.opt.cursorline = true
vim.opt.wrap = false -- Don't wrap lines
vim.opt.scrolloff = 10 -- Keep 10 lines above/below cursor
vim.opt.sidescrolloff = 8 -- keep columns left/right of cursor

vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.wildoptions:append({ "fuzzy", "pum" })
vim.opt.splitbelow = true
vim.opt.splitright = true
vim.opt.undofile = true
vim.opt.confirm = true
vim.opt.signcolumn = "yes"

vim.opt.autocomplete = true
vim.opt.completeopt = { "menuone", "noselect", "popup", "fuzzy" }
vim.opt.complete = { ".^20", "w^10", "b^10" } -- Words from loaded buffers; LSP is enabled on attach.

-- Search from :pwd, including dotfiles but respecting the project's ignore rules.
vim.opt.grepprg = "rg --no-config --vimgrep --smart-case --hidden --glob '!.git'"
vim.opt.grepformat = "%f:%l:%c:%m"
vim.o.findfunc = require("dot.util.find")

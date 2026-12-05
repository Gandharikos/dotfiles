vim.o.termguicolors = true
vim.cmd.colorscheme("catppuccin") -- Shipped in nightly's $VIMRUNTIME/colors.
vim.o.winborder = "rounded"
vim.o.pumborder = "rounded"

-- Keep the extra screen row: the statusline carries mode and pending keys.
vim.o.laststatus = 3
vim.o.showmode = false
vim.o.showcmdloc = "statusline"
vim.o.statusline = " [%{strtrans(mode())}] %<%f%m%r%=%{%v:lua.vim.diagnostic.status()%} %S %y %l:%v  %p%% "

vim.o.cmdheight = 0
vim.opt.messagesopt:append({ "maxheight:35", "pager:<CR>", "timeout:3500" })
require("vim._core.ui2").enable({
  msg = {
    targets = { default = "msg", list_cmd = "pager", confirm = "cmd", wildlist = "cmd" },
    msg = { height = 0.25 },
    dialog = { height = 0.4 },
    pager = { height = 0.65 },
  },
})

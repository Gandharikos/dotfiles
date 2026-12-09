local layout = require("util.layout")

local function augroup(name)
  return vim.api.nvim_create_augroup("lazyvim_" .. name, { clear = true })
end

vim.api.nvim_create_autocmd({ "FileType" }, {
  group = augroup("_hide_dap_repl"),
  pattern = "dap-repl",
  command = "set nobuflisted",
})

vim.api.nvim_create_autocmd({ "FileType" }, {
  group = augroup("_filetype_settings"),
  pattern = { "lua" },
  desc = "fix gf functionality inside .lua files",
  callback = function()
    ---@diagnostic disable: assign-type-mismatch
    -- credit: https://github.com/sam4llis/nvim-lua-gf
    vim.opt_local.include = [[\v<((do|load)file|require|reload)[^''"]*[''"]\zs[^''"]+]]
    vim.opt_local.includeexpr = "substitute(v:fname,'\\.','/','g')"
    vim.opt_local.suffixesadd:prepend(".lua")
    vim.opt_local.suffixesadd:prepend("init.lua")

    for _, path in pairs(vim.api.nvim_list_runtime_paths()) do
      vim.opt_local.path:append(path .. "/lua")
    end
  end,
})

vim.api.nvim_create_autocmd({ "FileType" }, {
  group = augroup("_filetype_settings"),
  pattern = "qf",
  command = "set nobuflisted",
})

vim.api.nvim_create_autocmd({ "BufEnter", "FileType" }, {
  desc = "don't auto comment new line",
  group = augroup("_comment"),
  pattern = "*",
  command = "setlocal formatoptions-=c formatoptions-=r formatoptions-=o",
})

vim.api.nvim_create_autocmd({ "BufReadPost" }, {
  group = augroup("fix_cr"),
  pattern = "quickfix",
  callback = function()
    vim.cmd([[
        nnoremap <silent> <buffer> <cr> <cr>
      ]])
  end,
})

vim.api.nvim_create_autocmd({ "CmdwinEnter" }, {
  group = augroup("fix_cr"),
  pattern = "*",
  callback = function()
    vim.cmd([[
        nnoremap <silent> <buffer> <cr> <cr>
      ]])
  end,
})

vim.api.nvim_create_autocmd({ "InsertLeave", "WinEnter" }, {
  callback = function()
    local ok, cl = pcall(vim.api.nvim_win_get_var, 0, "auto-cursorline")
    if ok and cl then
      vim.wo.cursorline = true
      vim.api.nvim_win_del_var(0, "auto-cursorline")
    end
  end,
})

vim.api.nvim_create_autocmd({ "InsertEnter", "WinLeave" }, {
  callback = function()
    local cl = vim.wo.cursorline
    if cl then
      vim.api.nvim_win_set_var(0, "auto-cursorline", cl)
      vim.wo.cursorline = false
    end
  end,
})

vim.api.nvim_create_autocmd({ "BufWritePre" }, {
  desc = "create directories when needed, when saving a file",
  group = augroup("better_backup"),
  callback = function(event)
    local file = vim.uv.fs_realpath(event.match) or event.match
    local backup = vim.fn.fnamemodify(file, ":p:~:h")
    backup = backup:gsub("[/\\]", "%%")
    vim.go.backupext = backup
  end,
})

-- NOTE: nix not respect my keymap settings, force it to work
if layout.is_colemak() then
  vim.api.nvim_create_autocmd({ "FileType" }, {
    pattern = "nix",
    callback = function()
      vim.keymap.set(
        "n",
        "K",
        "'nN'[v:searchforward].'zv'",
        { buffer = true, expr = true, desc = "Prev search result" }
      )
      vim.keymap.set("x", "K", "'nN'[v:searchforward]", { buffer = true, expr = true, desc = "Prev search result" })
      vim.keymap.set("o", "K", "'nN'[v:searchforward]", { buffer = true, expr = true, desc = "Prev search result" })
    end,
  })
end

-- Highlight matching brackets with same style as current line number
vim.api.nvim_create_autocmd({ "ColorScheme", "VimEnter" }, {
  group = augroup("matchparen_highlight"),
  callback = function()
    -- Link MatchParen to CursorLineNr for consistent styling
    vim.api.nvim_set_hl(0, "MatchParen", { link = "CursorLineNr" })
  end,
})

-- Report per-pane Neovim sessions to Rex via Program Resume Protocol (OSC 7577).
local osc7577_token = vim.env.OSC7577_TOKEN
vim.env.OSC7577_TOKEN = nil

if osc7577_token and osc7577_token ~= "" then
  local session_dir = vim.fn.stdpath("state") .. "/sessions"
  local rex_block = vim.env.REX_BLOCK
  local rex_session_file
  if rex_block and rex_block ~= "" then
    rex_session_file = session_dir .. "/rex-" .. rex_block:gsub("[^%w%-_]", "_") .. ".vim"
  end

  local function report_osc7577(session_file)
    if not session_file or session_file == "" then
      return
    end
    local argv = { "nvim", "-S", session_file }
    for i, arg in ipairs(argv) do
      argv[i] = vim.base64.encode(arg)
    end
    -- Neovim runs as a server child of its TUI parent; Rex tracks the TUI PID.
    local body = ("pid=%d:time=%d:argv=%s"):format(vim.uv.os_getppid(), os.time(), table.concat(argv, ","))
    local mac = vim.fn.sha256(body .. ":" .. osc7577_token)
    local seq = ("\27]7577;%s:mac=%s\27\\"):format(body, mac)
    if vim.api.nvim_ui_send then
      vim.api.nvim_ui_send(seq)
    else
      io.stderr:write(seq)
      io.stderr:flush()
    end
  end

  local function has_real_buffer()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= "" then
        return true
      end
    end
    return false
  end

  local function save_rex_session()
    if not has_real_buffer() then
      return
    end
    if rex_session_file then
      vim.fn.mkdir(session_dir, "p")
      pcall(vim.cmd, "silent! mksession! " .. vim.fn.fnameescape(rex_session_file))
      return
    end
    local ok, persistence = pcall(require, "persistence")
    if ok and persistence.save then
      pcall(persistence.save)
    end
  end

  local rex_resume_group = augroup("rex_osc7577_resume")

  vim.api.nvim_create_autocmd({ "SessionWritePost", "SessionLoadPost" }, {
    group = rex_resume_group,
    desc = "Report current session to Rex via OSC 7577",
    callback = function()
      report_osc7577(vim.v.this_session)
    end,
  })

  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "FocusLost" }, {
    group = rex_resume_group,
    desc = "Save per-pane session so Rex has an up-to-date OSC 7577 record",
    callback = function()
      vim.schedule(save_rex_session)
    end,
  })

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = rex_resume_group,
    desc = "Save per-pane session before Neovim exits",
    callback = save_rex_session,
  })

  if vim.v.this_session and vim.v.this_session ~= "" then
    report_osc7577(vim.v.this_session)
  end
end

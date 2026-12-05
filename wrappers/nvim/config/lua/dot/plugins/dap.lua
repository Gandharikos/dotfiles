vim.cmd.packadd("nvim-dap")
local dap = require("dap")

if vim.fn.executable("lldb-dap") == 1 then
  dap.adapters.lldb = { type = "executable", command = "lldb-dap" }
  dap.configurations.cpp = {
    {
      type = "lldb",
      request = "launch",
      name = "Launch executable",
      program = function()
        return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/", "file")
      end,
      cwd = "${workspaceFolder}",
    },
  }
  dap.configurations.c = dap.configurations.cpp
  dap.configurations.rust = dap.configurations.cpp
  dap.configurations.zig = dap.configurations.cpp
end

if vim.fn.executable("debugpy-adapter") == 1 then
  dap.adapters.debugpy = { type = "executable", command = "debugpy-adapter" }
  dap.configurations.python = {
    { type = "debugpy", request = "launch", name = "Launch current file", program = "${file}" },
  }
end

if vim.fn.executable("dlv") == 1 then
  dap.adapters.delve = {
    type = "server",
    port = "${port}",
    executable = { command = "dlv", args = { "dap", "-l", "127.0.0.1:${port}" } },
  }
  dap.configurations.go = {
    { type = "delve", request = "launch", name = "Launch current package", program = "${fileDirname}" },
  }
end

return dap

return function()
  local ft = vim.bo.filetype == "typescriptreact" and "typescript" or vim.bo.filetype
  local path = vim.api.nvim_get_runtime_file("snippets/" .. ft .. ".json", false)[1]
  if not path then
    vim.notify("No local snippets for " .. ft)
    return
  end
  local snippets = vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  vim.ui.select(vim.fn.sort(vim.tbl_keys(snippets)), { prompt = "Insert snippet:" }, function(name)
    if name then
      local body = snippets[name].body
      vim.snippet.expand(type(body) == "table" and table.concat(body, "\n") or body)
    end
  end)
end

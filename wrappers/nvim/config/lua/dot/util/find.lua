-- Give :find and its <Tab> completion the same scope as :grep, without a startup index.
return function(query, completing)
  if not completing and vim.fn.filereadable(query) == 1 then
    return { query }
  end
  local args = { "rg", "--no-config", "--files", "--null", "--hidden", "--glob", "!.git" }
  local result = vim.system(args, { cwd = vim.fn.getcwd() }):wait(2000)
  if result.code == 124 then
    vim.notify("File search timed out; :lcd to a smaller directory", vim.log.levels.WARN)
    return {}
  end
  local files = vim.split(result.stdout or "", "\0", { plain = true, trimempty = true })
  return query == "" and files or vim.fn.matchfuzzy(files, query)
end

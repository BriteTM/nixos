local function apply_direnv(path)
  local dir = vim.fn.fnamemodify(path, ":p:h")
  if vim.fn.isdirectory(dir) == 0 then
    return
  end

  if vim.fn.findfile(".envrc", dir .. ";") == "" then
    return
  end

  local direnv_bin = vim.fn.exepath("direnv")
  if direnv_bin == "" then
    direnv_bin = "/run/current-system/sw/bin/direnv"
  end

  local res = vim.system({ direnv_bin, "export", "json" }, { cwd = dir, text = true }):wait()
  if res.code ~= 0 or not res.stdout or res.stdout == "" then
    return
  end

  local ok, vars = pcall(vim.json.decode, res.stdout)
  if not ok or type(vars) ~= "table" then
    return
  end

  for k, v in pairs(vars) do
    if v == vim.NIL then
      vim.env[k] = nil
    else
      vim.env[k] = tostring(v)
    end
  end
end

return {
  "direnv/direnv.vim",
  lazy = false,
  priority = 1000,
  init = function()
    vim.g.direnv_auto = 0
  end,
  config = function()
    vim.api.nvim_create_autocmd({ "BufReadPre", "BufNewFile" }, {
      callback = function(args)
        if args.file ~= "" then
          apply_direnv(args.file)
        end
      end,
    })
  end,
}

vim.g.mapleader = " "
vim.opt.conceallevel = 2
vim.opt.scrolloff = 8
vim.opt.relativenumber = true
vim.o.cursorline = true
vim.opt.number = true;
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.wrap = false
vim.opt.linebreak = false
vim.opt.cmdheight = 0
vim.opt.laststatus = 3
vim.opt.winborder = "rounded"
vim.opt.fillchars:append({ eob = " " })

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "markdown", "typst" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
  end,
})

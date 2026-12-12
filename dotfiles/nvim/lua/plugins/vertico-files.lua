return {
  name = "vertico-files",
  dir = vim.fn.stdpath("config") .. "/lua/vertico-files",
  dependencies = {
    "nvim-telescope/telescope.nvim",
    "nvim-telescope/telescope-file-browser.nvim",
    "stevearc/oil.nvim",
  },
  keys = {
    {
      "<leader>.",
      function()
        require("vertico-files").open()
      end,
      desc = "Find file (buffer directory)",
    },
    {
      "<leader>fp",
      function()
        require("vertico-files").open(vim.fn.stdpath("config"))
      end,
      desc = "Find file in Neovim config",
    },
    {
      "<leader><CR>",
      function()
        require("vertico-files").bookmarks()
      end,
      desc = "Jump to bookmark",
    },
    {
      "<leader>bm",
      function()
        require("vertico-files").toggle_bookmark()
      end,
      desc = "Bookmark current file",
    },
  },
}

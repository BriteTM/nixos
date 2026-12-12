return {
  "nvim-telescope/telescope.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-telescope/telescope-file-browser.nvim",
  },
  config = function()
    local telescope = require("telescope")
    local fb_actions = telescope.extensions.file_browser.actions

    telescope.setup({
      extensions = {
        file_browser = {
          theme = "ivy",
          prompt_path = false,
          prompt_prefix = "Find file: ",
		  hide_parent_dir = true,
		  git_status = false,
          display_stat = { date = true, size = true, mode = true },
          hijack_netrw = false,
          grouped = true,
          hidden = true,
          respect_gitignore = false,
          initial_mode = "insert",
          layout_config = {
            height = 0.50,
          },
          mappings = {
            ["i"] = {
              ["<C-h>"] = fb_actions.goto_parent_dir,
            },
          },
        },
      },
    })

    telescope.load_extension("file_browser")
  end,
}

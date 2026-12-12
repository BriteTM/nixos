return {
  "stevearc/oil.nvim",
  lazy = false, -- Load immediately so :Oil, <leader>e, and `nvim .` always work
  dependencies = { "nvim-tree/nvim-web-devicons" },
  keys = {
    { "-", "<Cmd>Oil<CR>", desc = "Open Dired (Oil) in buffer directory" },
    { "<leader>e", "<Cmd>Oil<CR>", desc = "Open Dired (Oil) in buffer directory" },
  },
  opts = {
    default_file_explorer = true,
    delete_to_trash = true,
    skip_confirm_for_simple_edits = false,
    view_options = {
      show_hidden = true,
    },
    keymaps = {
      ["<CR>"] = "actions.select",
      ["<leader>e"] = "actions.parent",
      ["q"] = "actions.close",
      ["<C-c>"] = "actions.close",
      -- Toggle writable mode (like C-c C-p in Emacs wdired)
      ["<C-p>"] = {
        desc = "Toggle wdired writable mode",
        callback = function()
          vim.bo.modifiable = not vim.bo.modifiable
          vim.notify(vim.bo.modifiable and "wdired: WRITABLE (:w to apply)" or "dired: READ-ONLY")
        end,
      },
    },
  },
  config = function(_, opts)
    require("oil").setup(opts)

    vim.api.nvim_create_autocmd("FileType", {
      pattern = "oil",
      callback = function()
        -- Start in read-only Dired mode; press <C-p> (or i) to enter wdired
        vim.bo.modifiable = false

        -- Keep window-local cwd synced to this Oil buffer without altering global :pwd
        local dir = require("oil").get_current_dir()
        if dir then
          vim.cmd.lcd(vim.fn.fnameescape(dir))
        end
      end,
    })

    -- Also allow pressing 'i' or 'cw' to unlock wdired mode immediately if desired
    vim.api.nvim_create_autocmd("BufEnter", {
      pattern = "oil://*",
      callback = function()
        local dir = require("oil").get_current_dir()
        if dir then
          vim.cmd.lcd(vim.fn.fnameescape(dir))
        end
      end,
    })
  end,
}

return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  config = function()
    local p = {
      bg      = "#091d13",
      base1   = "#0c2418",
      base2   = "#112e20",
      base3   = "#183b2a",
      base6   = "#4d7361",
      fg      = "#baebd2",
      green   = "#27f58c",
      emerald = "#45ae79",
      teal    = "#5cd6c8",
      orange  = "#d96b52",
      red     = "#e06c65",
    }

    local gruber_forest = {
      normal = {
        a = { fg = p.bg, bg = p.green, gui = "bold" },
        b = { fg = p.fg, bg = p.base3 },
        c = { fg = p.fg, bg = p.base2 },
        x = { fg = p.fg, bg = p.base2 },
        y = { fg = p.fg, bg = p.base3 },
        z = { fg = p.bg, bg = p.emerald, gui = "bold" },
      },
      insert = {
        a = { fg = p.bg, bg = p.teal, gui = "bold" },
        z = { fg = p.bg, bg = p.teal, gui = "bold" },
      },
      visual = {
        a = { fg = p.bg, bg = p.orange, gui = "bold" },
        z = { fg = p.bg, bg = p.orange, gui = "bold" },
      },
      replace = {
        a = { fg = p.bg, bg = p.red, gui = "bold" },
        z = { fg = p.bg, bg = p.red, gui = "bold" },
      },
      command = {
        a = { fg = p.bg, bg = p.emerald, gui = "bold" },
        z = { fg = p.bg, bg = p.emerald, gui = "bold" },
      },
      inactive = {
        a = { fg = p.base6, bg = p.base1 },
        b = { fg = p.base6, bg = p.base1 },
        c = { fg = p.base6, bg = p.base1 },
      },
    }

    require("lualine").setup({
      options = {
        theme = gruber_forest,
        globalstatus = true,
        section_separators = "",
        component_separators = "",
      },
    })
  end,
}

return {
	"neovim/nvim-lspconfig",
	dependencies = {
		{
			"folke/lazydev.nvim",
			ft = "lua",
			opts = {
				library = {
					{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
				    { path = "/run/current-system/sw/share/hypr/stubs", words = { "hl%." } },
				},
			},
		},
	},
	config = function()
		vim.lsp.config("clangd", {
			cmd = {
				"clangd",
				"--query-driver=**/*gcc*,**/*g++*",
			},
		})

		vim.lsp.enable({ "lua_ls", "clangd", "tinymist" })
	end,
}

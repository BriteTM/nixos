return {
    'mrcjkb/rustaceanvim',
    version = '^9',
    lazy = false,
	init = function()
		vim.g.rustaceanvim = {
			server = {
				default_settings = {
					["rust-analyzer"] = {
						cachePriming = {
							enabled = false,
						},
						lru = {
							capacity = 64,
						},
						files = {
							excludeDirs = { ".direnv", ".git", "target"},
						},
					},
				},
			},
		}
	end,
}

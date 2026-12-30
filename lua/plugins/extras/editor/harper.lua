return {
	"neovim/nvim-lspconfig",
	recommended = function()
		return LazyVim.extras.wants({
			ft = { "markdown", "text", "tex", "typst", "gitcommit" },
		})
	end,
	opts = {
		servers = {
			harper_ls = {
				filetypes = { "markdown", "text", "tex", "typst", "gitcommit" },
			},
		},
	},
}

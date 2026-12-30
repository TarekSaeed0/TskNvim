return {
	recommended = {
		ft = { "gitcommit", "gitconfig", "gitrebase", "gitignore", "gitattributes" },
	},
	{ import = "lazyvim.plugins.extras.lang.git" },
	{
		"mfussenegger/nvim-lint",
		dependencies = {
			"mason-org/mason.nvim",
			optional = true,
			opts = { ensure_installed = { "gitlint" } },
		},
		opts = {
			linters_by_ft = {
				gitcommit = { "gitlint" },
			},
		},
	},
	{
		"sindrets/diffview.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		opts = {
			enhanced_diff_hl = true,
			use_icons = true,
			view = {
				merge_tool = {
					disable_diagnostics = true,
					winbar_info = true,
				},
			},
			file_panel = {
				listing_style = "list",
			},
		},
		config = function(_, opts)
			require("diffview").setup(opts)

			local function update_layout()
				local view = require("diffview.config").get_config().view
				local is_wide = vim.o.columns / vim.o.lines >= 2.4
				view.default.layout = is_wide and "diff2_horizontal" or "diff2_vertical"
				view.merge_tool.layout = is_wide and "diff3_mixed" or "diff3_vertical"
			end
			update_layout()
			vim.api.nvim_create_autocmd("VimResized", {
				group = vim.api.nvim_create_augroup("tsknvim_update_diffview_layout_on_resize", { clear = true }),
				callback = update_layout,
			})
		end,
		cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewToggleFiles", "DiffviewFocusFiles", "DiffviewFileHistory" },
		keys = {
			{
				"<leader>gv",
				function()
					local lib = require("diffview.lib")
					if lib.get_current_view() then
						vim.cmd("DiffviewClose")
					else
						vim.cmd("DiffviewOpen")
					end
				end,
				desc = "Toggle Diffview",
			},
		},
	},
}

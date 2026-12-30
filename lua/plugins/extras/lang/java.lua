local config_home = vim.env.XDG_CONFIG_HOME or vim.fs.normalize("~/.config")

return {
	recommended = function()
		return LazyVim.extras.wants({
			ft = "java",
			root = {
				"build.gradle",
				"build.gradle.kts",
				"build.xml",
				"pom.xml",
				"settings.gradle",
				"settings.gradle.kts",
			},
		})
	end,
	{ import = "lazyvim.plugins.extras.lang.java" },

	{
		"mfussenegger/nvim-jdtls",
		opts = {
			settings = {
				java = {
					format = {
						settings = {
							url = (function()
								local config_path = config_home .. "/jdtls-format.xml"
								---@diagnostic disable-next-line: inject-field
								if vim.uv.fs_stat(config_path) then
									return config_path
								end
							end)(),
						},
					},
				},
			},
		},
	},
	{
		"mfussenegger/nvim-lint",
		dependencies = {
			"mason-org/mason.nvim",
			optional = true,
			opts = { ensure_installed = { "checkstyle" } },
		},
		init = function()
			vim.api.nvim_create_autocmd("User", {
				group = vim.api.nvim_create_augroup("tsknvim_add_checkstyle_config_file_on_nvim_lint_load", { clear = true }),
				pattern = "LazyLoad",
				callback = function(args)
					if args.data == "nvim-lint" then
						local checkstyle = require("lint").linters.checkstyle

						local config_file = config_home .. "/checkstyle.xml"
						config_file = vim.uv.fs_stat(config_file) and config_file or "/sun_checks.xml"
						---@diagnostic disable-next-line: inject-field
						checkstyle.config_file = config_file

						return true
					end
				end,
			})
		end,
		opts = {
			linters_by_ft = {
				java = { "checkstyle" },
			},
		},
	},
}

return {
	{
		"mason-org/mason.nvim",
		opts = {
			ui = {
				border = "rounded",
				backdrop = 100,
				height = 0.8,
			},
		},
	},
	{
		"folke/snacks.nvim",
		---@module "snacks"
		---@type snacks.Config
		opts = {
			dashboard = {
				formats = {
					icon = function(item)
						if item.file and item.icon == "file" or item.icon == "directory" then
							return Snacks.dashboard.icon(item.file, item.icon)
						end
						return {
							{ "", hl = "SnacksDashboardIconLeftSeparator" },
							{ " " .. item.icon, width = 3, hl = "icon" },
							{ "", hl = "SnacksDashboardIconRightSeparator" },
						}
					end,
					desc = function(item)
						return {
							{ " " .. item.desc .. " ", hl = "desc", width = 17 },
							{ "", hl = "SnacksDashboardDescRightSeparator" },
						}
					end,
					key = function(item)
						return {
							{ "", hl = "SnacksDashboardKeyLeftSeparator" },
							{ " " .. item.key, width = 3, hl = "key" },
							{ "", hl = "SnacksDashboardKeyRightSeparator" },
						}
					end,
					footer = function(item)
						return { item.footer, align = "center" }
					end,
				},
				sections = {
					function(self)
						return { header = self.opts.preset.header, padding = 1 }
					end,
					---@param opts? {icon?:string}
					---@return snacks.dashboard.Section?
					function(opts)
						opts = opts or {}
						Snacks.dashboard.lazy_stats = Snacks.dashboard.lazy_stats
								and Snacks.dashboard.lazy_stats.startuptime > 0
								and Snacks.dashboard.lazy_stats
							or require("lazy.stats").stats()
						local ms = (math.floor(Snacks.dashboard.lazy_stats.startuptime * 100 + 0.5) / 100)
						local icon = opts.icon or "󱐋 "
						return {
							align = "center",
							text = {
								{ "", hl = "SnacksDashboardFooterLeftSeparator" },
								{
									" "
										.. icon
										.. "Neovim loaded "
										.. Snacks.dashboard.lazy_stats.loaded
										.. "/"
										.. Snacks.dashboard.lazy_stats.count
										.. " plugins in "
										.. ms
										.. "ms ",
									hl = "footer",
								},
								{ "", hl = "SnacksDashboardFooterRightSeparator" },
							},
						}
					end,
					{ height = 1 },
					{ section = "keys" },
					{ height = 1 },
					---@return snacks.dashboard.Section?
					function()
						local version = vim.version()
						return {
							align = "center",
							text = {
								{ "", hl = "SnacksDashboardFooterLeftSeparator" },
								{
									("  Neovim" .. (version.prerelease and " nightly" or "") .. " v%d.%d.%d "):format(
										version.major,
										version.minor,
										version.patch
									),
									hl = "footer",
								},
								{ "", hl = "SnacksDashboardFooterRightSeparator" },
							},
						}
					end,
				},
			},
			indent = {
				indent = {
					char = "▏",
				},
				scope = {
					char = "▏",
				},
			},
			image = {
				enabled = true,
				doc = {
					float = false,
				},
				convert = {
					notify = true,
				},
				math = {
					latex = {
						font_size = "normalsize",
					},
				},
			},
			notifier = {
				margin = { right = 0 },
				filter = function(notification)
					return vim.g.tsknvim_notifications ~= false or notification.level == "error"
				end,
			},
			picker = {
				---@diagnostic disable-next-line: missing-fields
				icons = {
					files = {
						dir = " ",
						dir_open = " ",
					},
				},
			},
			statuscolumn = { enabled = false },
			terminal = {
				---@diagnostic disable-next-line: missing-fields
				win = {
					wo = {
						winbar = "",
					},
				},
			},
			zen = {
				toggles = {
					line_number = false,
					relative_number = false,
					inlay_hints = false,
					indent = false,
					signcolumn = false,
					foldcolumn = false,
					tmuxstatusbar = false,
					notifications = false,
				},
			},
			styles = {
				---@diagnostic disable-next-line: missing-fields
				float = { backdrop = false },
				---@diagnostic disable-next-line: missing-fields
				notification = {
					wo = {
						winblend = 0,
						wrap = true,
					},
				},
				---@diagnostic disable-next-line: missing-fields
				zen = {
					backdrop = { bg = "#11111b", transparent = false, blend = 0 },
				},
				input = {
					width = 40,
					relative = "cursor",
					row = -3,
					col = 0,
				},
			},
		},
		config = function(_, opts)
			-- HACK: Snacks hardcodes 1 cell of padding after the icon and before the key,
			-- which is why this override is needed.
			---@diagnostic disable-next-line: inject-field
			require("snacks.dashboard").Dashboard.format = function(self, item)
				local width = item.indent or 0

				---@param fields string[]
				---@param opts {align?:"left"|"center"|"right", padding?:number, flex?:boolean, multi?:boolean}
				local function find(fields, opts)
					local flex = opts.flex and math.max(0, self.opts.width - width) or nil
					local texts = {} ---@type snacks.dashboard.Text[]
					for _, k in ipairs(fields) do
						if item[k] then
							vim.list_extend(texts, self:texts(self:format_field(item, k, flex)))
							if not opts.multi then
								break
							end
						end
					end
					if #texts == 0 then
						return { width = 0 }
					end
					local block = self:block(texts)
					block.width = block.width + (opts.padding or 0)
					width = width + block.width
					return block
				end

				local block = item.text and self:block(self:texts(item.text))
				local left = block and { width = 0 } or find({ "icon" }, { align = "left" })
				local right = block and { width = 0 } or find({ "label", "key" }, { align = "right" })
				local center = block or find({ "header", "footer", "title", "desc", "file" }, { flex = true, multi = true })

				local padding = self:padding(item)
				local ret = { width = self.opts.width } ---@type snacks.dashboard.Block
				for l = 1, math.max(#left, #center, #right, 1) + padding[1] do
					ret[l] = { width = 0 }
					left[l] = left[l] or { width = 0 }
					right[l] = right[l] or { width = 0 }
					center[l] = center[l] or { width = 0 }
					self:align(left[l], left.width, "left")
					if item.indent then
						self:align(left[l], left[l].width + item.indent, "right")
					end
					self:align(right[l], right.width, "right")
					self:align(center[l], self.opts.width - left[l].width - right[l].width, item.align)
					vim.list_extend(ret[l], left[l])
					vim.list_extend(ret[l], center[l])
					vim.list_extend(ret[l], right[l])
					ret[l].width = left[l].width + center[l].width + right[l].width
				end
				for _ = 1, padding[2] do
					table.insert(ret, 1, { width = self.opts.width })
				end
				return ret
			end

			require("snacks").setup(opts)

			Snacks.toggle.new({
				id = "signcolumn",
				name = "Sign Column",
				get = function()
					return not vim.opt.signcolumn:get():match("no")
				end,
				set = function(state)
					if state then
						vim.opt.signcolumn = "yes"
					else
						vim.opt.signcolumn = "no"
					end
				end,
			})

			Snacks.toggle.new({
				id = "foldcolumn",
				name = "Fold Column",
				get = function()
					return vim.wo.foldcolumn ~= "0"
				end,
				set = function(state)
					if state then
						vim.opt.foldcolumn = "1"
					else
						vim.opt.foldcolumn = "0"
					end
				end,
			})

			if vim.env.TMUX and vim.fn.executable("tmux") == 1 then
				local function tmux_status()
					local object = vim.system({ "tmux", "display-message", "-p", "#{status}" }, { text = true }):wait()
					return object.code == 0 and vim.trim(object.stdout) or nil
				end

				local function is_tmux_status_bar_shown()
					local status = tmux_status()
					return status ~= nil and status ~= "off"
				end

				local shown_status = "on"

				local function hide_tmux_status_bar()
					local status = tmux_status()
					if status and status ~= "off" then
						shown_status = status
					end
					vim.system({ "tmux", "set", "status", "off" })
				end

				local function show_tmux_status_bar()
					vim.system({ "tmux", "set", "status", shown_status })
				end

				Snacks.toggle.new({
					id = "tmuxstatusbar",
					name = "Tmux Status Bar",
					get = is_tmux_status_bar_shown,
					set = function(state)
						if state then
							pcall(vim.api.nvim_del_augroup_by_name, "tmux_status_bar_reshow")
							pcall(vim.api.nvim_del_augroup_by_name, "tmux_status_bar_rehide")
							show_tmux_status_bar()
						else
							hide_tmux_status_bar()
							vim.api.nvim_create_autocmd({ "VimLeavePre", "FocusLost", "VimSuspend" }, {
								group = vim.api.nvim_create_augroup("tmux_status_bar_reshow", { clear = true }),
								callback = function()
									show_tmux_status_bar()
									vim.api.nvim_create_autocmd({ "FocusGained", "VimResume" }, {
										group = vim.api.nvim_create_augroup("tmux_status_bar_rehide", { clear = true }),
										callback = function()
											hide_tmux_status_bar()
										end,
									})
								end,
							})
						end
					end,
				})
			end

			local mute_route
			Snacks.toggle
				.new({
					id = "notifications",
					name = "Notifications",
					get = function()
						return vim.g.tsknvim_notifications ~= false
					end,
					set = function(state)
						vim.g.tsknvim_notifications = state
						if not state then
							Snacks.notifier.hide()
						end

						if not LazyVim.is_loaded("noice.nvim") then
							return
						end

						local router = require("noice.message.router")

						router._routes = vim.tbl_filter(function(route)
							return route ~= mute_route
						end, router._routes)

						if not state then
							mute_route = router.add({
								filter = {
									any = {
										{
											event = "msg_show",
											["not"] = { any = { { kind = { "confirm", "confirm_sub" } }, { error = true } } },
										},
										{ event = "lsp" },
									},
								},
							}, 1)
						end
					end,
				})
				:map("<leader>uN")
		end,
	},
	{
		"folke/snacks.nvim",
		---@module "snacks"
		---@param opts snacks.Config
		opts = function(_, opts)
			local headers = {
				{
					big = "                ██  ██  ██  ██████                \n"
						.. "                ██  ██  ██      ██                \n"
						.. "                ██  ██  ██  ██████                \n"
						.. "                ██  ██  ██  ██  ██                \n"
						.. "        ██████  ██  ██  ██  ██████  ██████        \n"
						.. "        ██  ██  ██  ██  ██  ██      ██  ██        \n"
						.. "        ██████████████  ██  ██████  ██████        \n"
						.. "                            ██      ██            \n"
						.. "██████████  ██  ██  ██  ██  ██████  ██████████████\n"
						.. "██  ██  ██  ██  ██  ██  ██  ██      ██            \n"
						.. "██  ██████████████████████  ██████  ██████████████\n"
						.. "                            ██                    \n"
						.. "██████████████  ██████  ██  ██████  ██████████████\n"
						.. "                    ██                            \n"
						.. "██████████████  ██████  ██████████████████████  ██\n"
						.. "            ██      ██  ██  ██  ██  ██  ██  ██  ██\n"
						.. "██████████████  ██████  ██  ██  ██  ██  ██████████\n"
						.. "            ██      ██                            \n"
						.. "        ██████  ██████  ██  ██████████████        \n"
						.. "        ██  ██      ██  ██  ██  ██  ██  ██        \n"
						.. "        ██████  ██████  ██  ██  ██  ██████        \n"
						.. "                ██  ██  ██  ██  ██                \n"
						.. "                ██████  ██  ██  ██                \n"
						.. "                ██      ██  ██  ██                \n"
						.. "                ██████  ██  ██  ██                ",
					small = "        ▄ ▄ ▄ ▄▄▄        \n"
						.. "        █ █ █ ▄▄█        \n"
						.. "    ▄▄▄ █ █ █ █▄█ ▄▄▄    \n"
						.. "    █▄█▄█▄█ █ █▄▄ █▄█    \n"
						.. "▄▄▄▄▄ ▄ ▄ ▄ ▄ █▄▄ █▄▄▄▄▄▄\n"
						.. "█ █▄█▄█▄█▄█▄█ █▄▄ █▄▄▄▄▄▄\n"
						.. "▄▄▄▄▄▄▄ ▄▄▄ ▄ █▄▄ ▄▄▄▄▄▄▄\n"
						.. "▄▄▄▄▄▄▄ ▄▄█ ▄▄▄▄▄▄▄▄▄▄▄ ▄\n"
						.. "▄▄▄▄▄▄█ ▄▄█ █ █ █ █ █▄█▄█\n"
						.. "    ▄▄█ ▄▄█ ▄ ▄▄▄▄▄▄▄    \n"
						.. "    █▄█ ▄▄█ █ █ █ █▄█    \n"
						.. "        █▄█ █ █ █        \n"
						.. "        █▄▄ █ █ █        ",
				},
				{
					big = "██████  ██  ██  ██  ██  ██  ██\n"
						.. "██  ██  ██  ██  ██  ██  ██  ██\n"
						.. "██████████████████████  ██  ██\n"
						.. "██                      ██  ██\n"
						.. "██  ██  ██  ██  ██  ██  ██  ██\n"
						.. "    ██  ██  ██  ██      ██  ██\n"
						.. "██████  ██  ██  ██  ██  ██  ██\n"
						.. "██  ██  ██  ██  ██  ██  ██  ██\n"
						.. "██████████████  ██  ██  ██  ██\n"
						.. "                    ██  ██  ██\n"
						.. "██  ██    ████████  ██      ██\n"
						.. "    ██          ██  ██  ██  ██\n"
						.. "██  ██████████████  ██  ██  ██\n"
						.. "██  ██  ██  ██      ██  ██  ██\n"
						.. "██████  ██████  ██████  ██  ██\n"
						.. "                ██      ██  ██\n"
						.. "██████████████████  ██  ██  ██\n"
						.. "                    ██  ██  ██\n"
						.. "██████████  ██████  ██  ██  ██\n"
						.. "██  ██  ██      ██  ██  ██  ██\n"
						.. "██████  ██████████  ██████  ██\n"
						.. "██                  ██      ██\n"
						.. "██  ██  ██  ██████████  ██████",

					small = "▄▄▄ ▄ ▄ ▄ ▄ ▄ ▄\n"
						.. "█▄█▄█▄█▄█▄█ █ █\n"
						.. "█ ▄ ▄ ▄ ▄ ▄ █ █\n"
						.. "▄▄█ █ █ █ ▄ █ █\n"
						.. "█▄█▄█▄█ █ █ █ █\n"
						.. "▄ ▄  ▄▄▄▄ █ ▀ █\n"
						.. "▄ █▄▄▄▄▄█ █ █ █\n"
						.. "█▄█ █▄█ ▄▄█ █ █\n"
						.. "▄▄▄▄▄▄▄▄█ ▄ █ █\n"
						.. "▄▄▄▄▄ ▄▄▄ █ █ █\n"
						.. "█▄█ █▄▄▄█ █▄█ █\n"
						.. "█ ▄ ▄ ▄▄▄▄█ ▄▄█",
				},
			}

			---@diagnostic disable-next-line: missing-parameter
			math.randomseed()
			local header = headers[math.random(#headers)]

			if
				select(2, header.big:gsub("\n", "\n")) + 3 + #opts.dashboard.preset.keys + 2 <= vim.opt.lines:get()
				and vim.fn.strdisplaywidth(header.big:match("([^\r\n]*)")) < vim.opt.columns:get()
			then
				opts.dashboard.preset.header = header.big
			else
				opts.dashboard.preset.header = header.small
			end
		end,
	},
	{
		"folke/noice.nvim",
		enabled = not vim.g.tsknvim_performance,
		---@module "noice"
		---@type NoiceConfig
		opts = {
			presets = {
				bottom_search = false,
				command_palette = false,
				lsp_doc_border = true,
			},
			routes = {},
			lsp = {
				progress = {
					view = "notify",
				},
			},
			views = {
				notify = { replace = true },
			},
		},
	},
	{
		"nvim-mini/mini.icons",
		opts = {
			default = {
				directory = { glyph = "", hl = "MiniIconsCyan" },
			},
		},
	},
	{
		"rcarriga/nvim-dap-ui",
		---@module "dapui"
		---@type dapui.Config
		---@diagnostic disable-next-line: missing-fields
		opts = {
			wrap = true,
			layouts = {
				{
					elements = {
						{
							id = "scopes",
							size = 0.25,
						},
						{ id = "breakpoints", size = 0.25 },
						{ id = "stacks", size = 0.25 },
						{ id = "watches", size = 0.25 },
					},
					size = 25,
					position = "left",
				},
				{
					elements = {
						"repl",
						"console",
					},
					size = 8,
					position = "bottom",
				},
			},
		},
	},
}

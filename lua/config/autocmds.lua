-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

---@param buffer integer
---@return string? root
local function find_lsp_root(buffer)
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buffer })) do
		if
			client.root_dir
			---@diagnostic disable-next-line: undefined-field
			and client.config.filetypes
			---@diagnostic disable-next-line: undefined-field
			and vim.list_contains(client.config.filetypes, vim.bo[buffer].filetype)
		then
			return client.root_dir
		end
	end
end

local root_markers = {
	".project-root",
	{ ".git", ".jj", ".hg", ".svn" },
	"pubspec.yaml",
	{
		"package-lock.json",
		"pnpm-lock.yaml",
		"pnpm-workspace.yaml",
		"yarn.lock",
		"bun.lock",
		"bun.lockb",
		"lerna.json",
		"nx.json",
		"go.work",
		"Cargo.lock",
		"uv.lock",
		"poetry.lock",
		"mvnw",
		"gradlew",
		"settings.gradle",
		"settings.gradle.kts",
		"lazy-lock.json",
		"nvim-pack-lock.json",
	},
	{
		"package.json",
		"tsconfig.json",
		"jsconfig.json",
		"deno.json",
		"deno.jsonc",
		"pyproject.toml",
		"setup.py",
		"setup.cfg",
		"Pipfile",
		"requirements.txt",
		"pyrightconfig.json",
		"Cargo.toml",
		"go.mod",
		"pom.xml",
		"build.gradle",
		"build.gradle.kts",
		"build.xml",
		".luarc.json",
		".luarc.jsonc",
		".neoconf.json",
		"neoconf.json",
		".stylua.toml",
		"stylua.toml",
		".luacheckrc",
		"selene.toml",
	},
	{ ".clangd", "compile_commands.json", "compile_flags.txt" },
	{ "CMakeLists.txt", "meson.build", "configure.ac", "Makefile" },
}

---@param buffer integer
---@return string? root
local function find_marker_root(buffer)
	return vim.fs.root(buffer, root_markers)
end

---@param buffer integer
---@return string? root
local function find_root(buffer)
	return find_lsp_root(buffer) or find_marker_root(buffer)
end

---@param buffer integer
local function set_root(buffer)
	if vim.v.vim_did_enter == 0 or buffer ~= vim.api.nvim_get_current_buf() then
		return
	end

	if vim.bo[buffer].buftype ~= "" then
		return
	end

	local root = find_root(buffer)
	if root and root ~= vim.fn.getcwd() and root ~= vim.env.HOME and vim.fn.isdirectory(root) == 1 then
		vim.api.nvim_set_current_dir(root)
	end
end

vim.api.nvim_create_autocmd({ "BufEnter", "LspAttach" }, {
	group = vim.api.nvim_create_augroup("tsknvim_auto_cd_to_project_root", { clear = true }),
	callback = function(args)
		set_root(args.buf)
	end,
})

local function set_if_changed(window, name, value)
	if vim.wo[window][name] ~= value then
		vim.wo[window][name] = value
	end
end

vim.g.tsknvim_in_focus = true
if not vim.g.tsknvim_performance then
	vim.api.nvim_create_autocmd("FocusGained", {
		group = vim.api.nvim_create_augroup("tsknvim_set_in_focus_on_focus_gained", { clear = true }),
		callback = function()
			vim.g.tsknvim_in_focus = true
		end,
	})
	vim.api.nvim_create_autocmd("FocusLost", {
		group = vim.api.nvim_create_augroup("tsknvim_unset_in_focus_on_focus_lost", { clear = true }),
		callback = function()
			vim.g.tsknvim_in_focus = false
		end,
	})

	vim.api.nvim_create_autocmd({ "WinEnter", "FocusGained" }, {
		group = vim.api.nvim_create_augroup("tsknvim_show_cursorline_in_current_window", { clear = true }),
		callback = function()
			if vim.w.cursorline_hidden then
				vim.wo.cursorline = true
				vim.w.cursorline_hidden = nil
			end
		end,
	})
	vim.api.nvim_create_autocmd({ "WinLeave", "FocusLost" }, {
		group = vim.api.nvim_create_augroup("tsknvim_hide_cursorline_in_non_current_window", { clear = true }),
		callback = function()
			if vim.wo.cursorline then
				vim.w.cursorline_hidden = true
				vim.wo.cursorline = false
			end
		end,
	})

	local function define_highlight_groups()
		---@diagnostic disable-next-line: param-type-mismatch
		vim.api.nvim_set_hl(0, "NormalC", vim.api.nvim_get_hl(0, { name = "Normal" }))
		vim.api.nvim_set_hl(0, "Normal", { link = "NormalC" })
		---@diagnostic disable-next-line: param-type-mismatch
		vim.api.nvim_set_hl(0, "NormalFloatC", vim.api.nvim_get_hl(0, { name = "NormalFloat" }))
		---@diagnostic disable-next-line: param-type-mismatch
		vim.api.nvim_set_hl(0, "NormalFloatNC", vim.api.nvim_get_hl(0, { name = "NormalNC" }))
		---@diagnostic disable-next-line: param-type-mismatch
		vim.api.nvim_set_hl(0, "NormalFloat", { link = "NormalFloatC" })
	end

	vim.api.nvim_create_autocmd("ColorScheme", {
		group = vim.api.nvim_create_augroup("tsknvim_define_highlight_groups", { clear = true }),
		callback = define_highlight_groups,
	})
	if vim.g.colors_name then
		define_highlight_groups()
	end

	vim.defer_fn(function()
		vim.api.nvim_set_decoration_provider(
			vim.api.nvim_create_namespace("tsknvim_highlight_non_current_floating_windows"),
			{
				on_start = function()
					local current_window = vim.api.nvim_get_current_win()
					for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
						local highlights = {}
						for highlight_from, highlight_to in
							vim.api.nvim_get_option_value("winhighlight", { win = window }):gmatch("([^,]+):([^,]+)")
						do
							highlights[highlight_from] = highlight_to
						end

						local config = vim.api.nvim_win_get_config(window)
						if config and (config.external or config.relative ~= "") then
							if highlights.Normal == "NormalC" or highlights.Normal == "NormalNC" then
								highlights.Normal = nil
							end

							local highlight = highlights.NormalFloat or highlights.Normal
							if highlight then
								while highlight ~= "NormalFloatC" and highlight ~= "NormalFloatNC" do
									highlight = vim.api.nvim_get_hl(0, { name = highlight }).link
									if not highlight then
										goto skip_window
									end
								end
							end

							highlights.NormalFloat = (window == current_window and vim.g.tsknvim_in_focus) and "NormalFloatC"
								or "NormalFloatNC"
						else
							local highlight = highlights.Normal
							if highlight then
								while highlight ~= "NormalC" and highlight ~= "NormalNC" do
									highlight = vim.api.nvim_get_hl(0, { name = highlight }).link
									if not highlight then
										goto skip_window
									end
								end
							end

							highlights.Normal = (window == current_window and vim.g.tsknvim_in_focus) and "NormalC" or "NormalNC"
						end

						highlights.LineNr = (window == current_window and vim.g.tsknvim_in_focus) and "LineNrC" or "LineNrNC"
						if vim.wo[window].number then
							set_if_changed(window, "relativenumber", window == current_window and vim.g.tsknvim_in_focus)
						end

						local winhighlight = vim
							.iter(highlights)
							:map(function(key, value)
								return key .. ":" .. value
							end)
							:totable()
						table.sort(winhighlight)
						set_if_changed(window, "winhighlight", table.concat(winhighlight, ","))

						::skip_window::
					end
				end,
			}
		)
	end, 0)

	local function continue_statuscolumn()
		local namespace = vim.api.nvim_create_namespace("tsknvim_continue_statuscolumn_after_end_of_buffer")
		local virtual_line = { { "" } }
		local virtual_lines = {}

		local function fill(window, buffer)
			if not vim.wo[window].number then
				return
			end

			for _ = #virtual_lines, vim.api.nvim_win_get_height(window) do
				table.insert(virtual_lines, virtual_line)
			end

			local last_line = math.max(0, vim.api.nvim_buf_line_count(buffer) - 1)
			local mark = vim.api.nvim_buf_get_extmark_by_id(buffer, namespace, 1, { details = true })
			if mark[1] == last_line and #mark[3].virt_lines >= #virtual_lines then
				return
			end

			vim.api.nvim_buf_set_extmark(buffer, namespace, last_line, 0, { id = 1, virt_lines = virtual_lines })
		end

		for _, window in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
			fill(window, vim.api.nvim_win_get_buf(window))
		end

		vim.defer_fn(function()
			vim.api.nvim_set_decoration_provider(namespace, {
				on_win = function(_, window, buffer)
					vim.schedule(function()
						if vim.api.nvim_win_is_valid(window) and vim.api.nvim_buf_is_valid(buffer) then
							fill(window, buffer)
						end
					end)
				end,
			})
		end, 0)
	end

	if vim.v.vim_did_enter == 1 then
		continue_statuscolumn()
	else
		vim.api.nvim_create_autocmd("VimEnter", { callback = continue_statuscolumn, once = true })
	end
else
	vim.opt.cmdheight = 0
	vim.api.nvim_create_autocmd("CmdlineEnter", {
		group = vim.api.nvim_create_augroup("tsknvim_show_command_line_on_enter", { clear = true }),
		callback = function()
			vim.opt.cmdheight = 1
		end,
	})
	vim.api.nvim_create_autocmd("CmdlineLeave", {
		group = vim.api.nvim_create_augroup("tsknvim_hide_command_line_on_leave", { clear = true }),
		callback = function()
			vim.opt.cmdheight = 0
		end,
	})
end

vim.api.nvim_create_autocmd({ "VimEnter", "UIEnter", "BufAdd", "BufDelete" }, {
	group = vim.api.nvim_create_augroup("tsknvim_hide_tabline_for_empty_buffer_list", { clear = true }),
	callback = function()
		vim.schedule(function()
			local buffers = vim.tbl_filter(function(buffer)
				return vim.api.nvim_buf_is_valid(buffer) and vim.api.nvim_get_option_value("buflisted", { buf = buffer })
			end, vim.api.nvim_list_bufs())

			if #buffers > 0 then
				vim.opt.showtabline = 2
			else
				vim.opt.showtabline = 0
			end
		end)
	end,
})

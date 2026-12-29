local ffi = require("ffi")

-- copied from Neovim v0.13.0 with every C name prefixed by tsknvim_, because LuaJIT shares one namespace
-- across plugins and keeps the first declaration of a name.
ffi.cdef([[
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/pos_defs.h#L6
	typedef int32_t tsknvim_linenr_T;
 
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/types_defs.h#L23
	typedef int tsknvim_handle_T;
 
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/types_defs.h#L67
	typedef struct tsknvim_window_S tsknvim_win_T;
 
	// REMOTE_TYPE(Window)
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/api/private/defs.h#L87
	typedef tsknvim_handle_T tsknvim_Window;
 
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/api/private/defs.h#L31-L35
	typedef enum {
		tsknvim_kErrorTypeNone = -1,
		tsknvim_kErrorTypeException,
		tsknvim_kErrorTypeValidation,
	} tsknvim_ErrorType;
 
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/api/private/defs.h#L66-L69
	typedef struct {
		tsknvim_ErrorType type;
		char *msg;
	} tsknvim_Error;
 
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/fold_defs.h#L7-L13
	typedef struct {
		tsknvim_linenr_T fi_lnum;  ///< line number where fold starts
		int fi_level;              ///< level of the fold; when this is zero the
		                           ///< other fields are invalid
		int fi_low_level;          ///< lowest fold level that starts in the same line
		tsknvim_linenr_T fi_lines;
	} tsknvim_foldinfo_T;
 
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/fold.c#L304
	tsknvim_foldinfo_T tsknvim_fold_info(tsknvim_win_T *win, tsknvim_linenr_T lnum) __asm__("fold_info");
 
	// https://github.com/neovim/neovim/blob/v0.13.0/src/nvim/api/private/helpers.c#L279
	tsknvim_win_T *tsknvim_find_window_by_handle(tsknvim_Window window, tsknvim_Error *err)
		__asm__("find_window_by_handle");
]])

---@class FoldInfo
---@field fi_lnum number
---@field fi_level number
---@field li_low_level number
---@field fi_lines number

---@param winid integer
---@param line integer
---@return FoldInfo?
local function fold_info(winid, line)
	local error = ffi.new("tsknvim_Error", { type = ffi.C.tsknvim_kErrorTypeNone })
	local window = ffi.C.tsknvim_find_window_by_handle(winid, error)
	if window == nil then
		return
	end

	return ffi.C.tsknvim_fold_info(window, line)
end

---@param winid integer
---@param line integer
---@return FoldInfo?
local function fold_info_starting_at(winid, line)
	local info = fold_info(winid, line)
	if info and info.fi_level > 0 and info.fi_lnum == line then
		return info
	end
end

local foldcolumn = {
	static = {
		fold_open_icon = vim.opt.fillchars:get().foldopen,
		fold_closed_icon = vim.opt.fillchars:get().foldclose,
	},
	provider = function(self)
		local line = vim.v.lnum
		local info = fold_info_starting_at(0, line)
		if not info then
			return "  "
		end

		if info.fi_lines > 0 then
			return self.fold_open_icon .. " "
		else
			return self.fold_closed_icon .. " "
		end
	end,
	on_click = {
		callback = function(_, minwid)
			local line = vim.fn.getmousepos().line
			local info = fold_info_starting_at(minwid, line)
			if not info then
				return
			end

			if info.fi_lines > 0 then
				vim.fn.win_execute(minwid, ("noautocmd %dfoldclose"):format(line))
			else
				vim.fn.win_execute(minwid, ("noautocmd %dfoldopen"):format(line))
			end
		end,
		name = "heirline_fold_callback",
		minwid = function()
			return vim.api.nvim_get_current_win()
		end,
	},
	condition = function()
		return vim.wo.foldcolumn ~= "0"
	end,
}

-- NOTE: The FFI is required here and the following isn't used due to %C having its own highlight
-- that can't be overwriten and using nvim_eval_statusline() doesn't work since it never sets
-- statuscol.lnum (in src/nvim/api/vim.c), so no line is ever recognized as the start of an open fold.
--[[ local foldcolumn = {
	provider = "%C ",
	condition = function()
		return vim.wo.foldcolumn ~= "0"
	end,
} ]]

return foldcolumn

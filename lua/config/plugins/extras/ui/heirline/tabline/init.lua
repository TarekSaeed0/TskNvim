local buffers = require("config.plugins.extras.ui.heirline.tabline.components.buffers")
local right_offset = require("config.plugins.extras.ui.heirline.tabline.components.right_offset")

local tabline = {
	buffers,
	right_offset,
	hl = "TabLineFill",
}

return tabline

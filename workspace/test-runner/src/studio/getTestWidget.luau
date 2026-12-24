local PluginGuiService = game:GetService("PluginGuiService")

local constants = require("@root/constants")

-- How long to wait for the widget to be laid out before giving up.
local LAYOUT_TIMEOUT = 2

--[[
	Returns the plugin widget that Studio specs render into. The test gateway
	creates and shows it while `lute run test --studio` runs, so a Studio spec
	run any other way finds no widget and fails here.
]]
local function getTestWidget(): DockWidgetPluginGui
	local widget = PluginGuiService:FindFirstChild(constants.TEST_WIDGET_NAME)
	if not widget or not widget:IsA("DockWidgetPluginGui") then
		error(`no {constants.TEST_WIDGET_NAME} widget. Run Studio specs with \`lute run test --studio\``)
	end

	-- A widget lays out a frame after it's shown, and has no size until then.
	local elapsed = 0
	while widget.AbsoluteSize.X == 0 do
		elapsed += task.wait()
		if elapsed > LAYOUT_TIMEOUT then
			error(`{constants.TEST_WIDGET_NAME} wasn't laid out within {LAYOUT_TIMEOUT} seconds`)
		end
	end

	return widget
end

return getTestWidget

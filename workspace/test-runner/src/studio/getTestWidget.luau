local Players = game:GetService("Players")

local constants = require("@root/constants")

local function findTestWidget(): DockWidgetPluginGui?
	local ok, pluginGuiService = pcall(game.GetService, game, "PluginGuiService")
	if not ok or not pluginGuiService then
		return nil
	end
	local existing = pluginGuiService:FindFirstChild(constants.TEST_WIDGET_NAME)
	if existing and existing:IsA("DockWidgetPluginGui") then
		return existing
	end
	return nil
end

-- Seconds to wait for the returned LayerCollector to get a non-zero width.
local LAYOUT_TIMEOUT = 2

--[[
	Returns the `LayerCollector` that interactive UI specs render into, waiting
	until it has a non-zero `AbsoluteSize.X` before returning.

	When a `DockWidgetPluginGui` named `constants.TEST_WIDGET_NAME` already
	exists in `PluginGuiService` (as created by `createTestGateway` during
	`lute run test --studio`), this returns it. Otherwise it creates or reuses a
	`ScreenGui` of the same name under `Players.LocalPlayer.PlayerGui` (used by
	`lute run test --emulated --journeys`), and errors if neither a plugin widget nor a
	local player is available.
]]
local function getTestWidget(): LayerCollector
	local existing = findTestWidget()
	local widget: LayerCollector

	if existing then
		widget = existing
	else
		local localPlayer = Players.LocalPlayer
		if not localPlayer then
			error(
				`no {constants.TEST_WIDGET_NAME} widget. Run journeys with \`lute run test --emulated --journeys\` or \`--studio\``
			)
		end

		local playerGui = localPlayer:WaitForChild("PlayerGui")
		local screenGui = playerGui:FindFirstChild(constants.TEST_WIDGET_NAME)
		if screenGui and screenGui:IsA("ScreenGui") then
			widget = screenGui
		else
			local created = Instance.new("ScreenGui")
			created.Name = constants.TEST_WIDGET_NAME
			created.IgnoreGuiInset = true
			created.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			created.Parent = playerGui
			widget = created
		end
	end

	-- Newly created widgets and ScreenGuis start at zero width until a layout
	-- pass runs, so poll until AbsoluteSize.X is populated.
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

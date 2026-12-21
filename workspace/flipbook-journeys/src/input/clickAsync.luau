local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local inputTiming = require("@root/input/inputTiming")

local LAYOUT_TIMEOUT = 2

export type ClickOptions = {
	speed: number?,
	isFastForward: boolean?,
}

--[[
	Studio lays out GUI between frames, so a newly rendered element may not
	have its final size or position on the frame it mounts. Wait until `target`
	is non-zero sized and stays at the same position for one Heartbeat.
]]
local function waitForStableBounds(target: GuiObject)
	local elapsed = 0
	local lastPosition = target.AbsolutePosition
	local lastSize = target.AbsoluteSize

	while true do
		elapsed += RunService.Heartbeat:Wait()
		local isSized = target.AbsoluteSize.X > 0 and target.AbsoluteSize.Y > 0
		local isStill = target.AbsolutePosition == lastPosition and target.AbsoluteSize == lastSize
		if isSized and isStill then
			return
		end
		if elapsed > LAYOUT_TIMEOUT then
			error(`{target:GetFullName()} wasn't laid out within {LAYOUT_TIMEOUT} seconds`)
		end
		lastPosition = target.AbsolutePosition
		lastSize = target.AbsoluteSize
	end
end

--[[
	Clicks the center of a GuiObject inside a plugin widget using real virtual
	input so Studio performs hit-testing, hover transitions, and clipping just
	as it would for a person's mouse.
]]
local function clickAsync(widget: DockWidgetPluginGui, target: GuiObject, options: ClickOptions?)
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local timing =
		inputTiming.forSpeed(if options then options.speed else nil, if options then options.isFastForward else nil)

	waitForStableBounds(target)

	local position = target.AbsolutePosition - widget.AbsolutePosition + target.AbsoluteSize / 2

	virtualInput:SendMousePosition(position)
	task.wait(timing.move)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
	task.wait(timing.press)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
	task.wait(timing.release)
end

return clickAsync

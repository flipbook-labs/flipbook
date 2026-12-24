local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local inputFeed = require("@root/input/inputFeed")
local inputTiming = require("@root/input/inputTiming")
local virtualCursor = require("@root/input/virtualCursor")

local LAYOUT_TIMEOUT = 2

export type ClickOptions = {
	speed: number?,
	isFastForward: boolean?,
	isCancelled: (() -> boolean)?,
}

--[[
	Studio lays out GUI between frames, so a newly rendered element may not
	have its final size or position on the frame it mounts. Wait until `target`
	is non-zero sized and stays at the same position for one Heartbeat.
]]
local function waitForStableBounds(target: GuiObject, isCancelled: (() -> boolean)?): boolean
	if isCancelled and isCancelled() then
		return false
	end

	local elapsed = 0
	local lastPosition = target.AbsolutePosition
	local lastSize = target.AbsoluteSize

	while true do
		elapsed += RunService.Heartbeat:Wait()
		if isCancelled and isCancelled() then
			return false
		end
		local isSized = target.AbsoluteSize.X > 0 and target.AbsoluteSize.Y > 0
		local isStill = target.AbsolutePosition == lastPosition and target.AbsoluteSize == lastSize
		if isSized and isStill then
			return true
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
local function clickAsync(widget: LayerCollector, target: GuiObject, options: ClickOptions?)
	local isCancelled = if options then options.isCancelled else nil
	if isCancelled and isCancelled() then
		return
	end

	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local timing =
		inputTiming.forSpeed(if options then options.speed else nil, if options then options.isFastForward else nil)

	if not waitForStableBounds(target, isCancelled) then
		return
	end

	local position = target.AbsolutePosition - widget.AbsolutePosition + target.AbsoluteSize / 2

	virtualCursor.glideToAsync(widget, position, options)
	if isCancelled and isCancelled() then
		return
	end
	virtualInput:SendMousePosition(position)
	if not inputTiming.waitAsync(timing.move, isCancelled) then
		return
	end

	virtualCursor.highlightTarget(widget, target, options)
	virtualCursor.press(widget, position)
	inputFeed.pushClick(widget, options)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
	local completedPress = inputTiming.waitAsync(timing.press, isCancelled)
	virtualCursor.release(widget, position)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
	if not completedPress then
		return
	end
	inputTiming.waitAsync(timing.release, isCancelled)
end

return clickAsync

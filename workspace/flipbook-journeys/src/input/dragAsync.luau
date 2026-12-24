local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local inputFeed = require("@root/input/inputFeed")
local inputTiming = require("@root/input/inputTiming")
local virtualCursor = require("@root/input/virtualCursor")

local DEFAULT_DURATION = 0.6
local FAST_FORWARD_STEPS = 4
local LAYOUT_TIMEOUT = 2
local WIDGET_EDGE_PADDING = 4

export type DragOptions = {
	duration: number?,
	speed: number?,
	isFastForward: boolean?,
	isCancelled: (() -> boolean)?,
}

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

local function clampToWidget(widget: LayerCollector, position: Vector2): Vector2
	local maxX = math.max(WIDGET_EDGE_PADDING, widget.AbsoluteSize.X - WIDGET_EDGE_PADDING)
	local maxY = math.max(WIDGET_EDGE_PADDING, widget.AbsoluteSize.Y - WIDGET_EDGE_PADDING)
	return Vector2.new(
		math.clamp(position.X, WIDGET_EDGE_PADDING, maxX),
		math.clamp(position.Y, WIDGET_EDGE_PADDING, maxY)
	)
end

--[[
	Presses on the center of `target` and drags smoothly by `delta` over
	Heartbeat frames using virtual mouse input so UIDragDetector and pointer
	listeners observe a continuous drag and clean release.
]]
local function dragAsync(widget: LayerCollector, target: GuiObject, delta: Vector2, options: DragOptions?)
	local isCancelled = if options then options.isCancelled else nil
	if isCancelled and isCancelled() then
		return
	end

	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local speed = if options then options.speed else nil
	local isFastForward = if options then options.isFastForward else nil
	local timing = inputTiming.forSpeed(speed, isFastForward)

	if not waitForStableBounds(target, isCancelled) then
		return
	end

	local startPos = target.AbsolutePosition - widget.AbsolutePosition + target.AbsoluteSize / 2
	local endPos = clampToWidget(widget, startPos + delta)

	virtualCursor.glideToAsync(widget, startPos, {
		speed = speed,
		isFastForward = isFastForward,
		isCancelled = isCancelled,
	})
	if isCancelled and isCancelled() then
		return
	end
	virtualInput:SendMousePosition(startPos)
	if not inputTiming.waitAsync(timing.move, isCancelled) then
		return
	end

	virtualCursor.highlightTarget(widget, target, {
		isFastForward = isFastForward,
	})
	virtualCursor.press(widget, startPos)
	inputFeed.pushDrag(widget, endPos - startPos, {
		isFastForward = isFastForward,
	})
	virtualInput:SendMouseButton(startPos, Enum.UserInputType.MouseButton1, true)
	local lastPos = startPos
	if not inputTiming.waitAsync(timing.press, isCancelled) then
		virtualCursor.release(widget, lastPos)
		virtualInput:SendMouseButton(lastPos, Enum.UserInputType.MouseButton1, false)
		return
	end

	if isFastForward then
		for stepIndex = 1, FAST_FORWARD_STEPS do
			if isCancelled and isCancelled() then
				virtualCursor.release(widget, lastPos)
				virtualInput:SendMouseButton(lastPos, Enum.UserInputType.MouseButton1, false)
				return
			end
			local alpha = stepIndex / FAST_FORWARD_STEPS
			lastPos = startPos:Lerp(endPos, alpha)
			virtualCursor.moveTo(widget, lastPos)
			virtualInput:SendMousePosition(lastPos)
			RunService.Heartbeat:Wait()
		end
	else
		local baseDuration = if options and options.duration then options.duration else DEFAULT_DURATION
		local factor = if speed and speed > 0 then speed else 1
		local effectiveDuration = math.max(0.08, baseDuration / factor)

		local elapsed = 0
		while elapsed < effectiveDuration do
			local dt = RunService.Heartbeat:Wait()
			if isCancelled and isCancelled() then
				virtualCursor.release(widget, lastPos)
				virtualInput:SendMouseButton(lastPos, Enum.UserInputType.MouseButton1, false)
				return
			end
			elapsed += dt
			local t = math.clamp(elapsed / effectiveDuration, 0, 1)
			local eased = t * t * (3 - 2 * t)
			lastPos = startPos:Lerp(endPos, eased)
			virtualCursor.moveTo(widget, lastPos)
			virtualInput:SendMousePosition(lastPos)
		end
	end

	if isCancelled and isCancelled() then
		virtualCursor.release(widget, lastPos)
		virtualInput:SendMouseButton(lastPos, Enum.UserInputType.MouseButton1, false)
		return
	end

	virtualCursor.moveTo(widget, endPos)
	virtualInput:SendMousePosition(endPos)
	local completedPress = inputTiming.waitAsync(timing.press, isCancelled)
	virtualCursor.release(widget, endPos)
	virtualInput:SendMouseButton(endPos, Enum.UserInputType.MouseButton1, false)
	if not completedPress then
		return
	end
	inputTiming.waitAsync(timing.release, isCancelled)
end

return dragAsync

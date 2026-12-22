local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local inputTiming = require("@root/input/inputTiming")

local DEFAULT_DURATION = 0.6
local FAST_FORWARD_STEPS = 4
local LAYOUT_TIMEOUT = 2
local WIDGET_EDGE_PADDING = 4

export type DragOptions = {
	duration: number?,
	speed: number?,
	isFastForward: boolean?,
}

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

local function clampToWidget(widget: DockWidgetPluginGui, position: Vector2): Vector2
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
local function dragAsync(widget: DockWidgetPluginGui, target: GuiObject, delta: Vector2, options: DragOptions?)
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local speed = if options then options.speed else nil
	local isFastForward = if options then options.isFastForward else nil
	local timing = inputTiming.forSpeed(speed, isFastForward)

	waitForStableBounds(target)

	local startPos = target.AbsolutePosition - widget.AbsolutePosition + target.AbsoluteSize / 2
	local endPos = clampToWidget(widget, startPos + delta)

	virtualInput:SendMousePosition(startPos)
	task.wait(timing.move)
	virtualInput:SendMouseButton(startPos, Enum.UserInputType.MouseButton1, true)
	task.wait(timing.press)

	if isFastForward then
		for stepIndex = 1, FAST_FORWARD_STEPS do
			local alpha = stepIndex / FAST_FORWARD_STEPS
			virtualInput:SendMousePosition(startPos:Lerp(endPos, alpha))
			RunService.Heartbeat:Wait()
		end
	else
		local baseDuration = if options and options.duration then options.duration else DEFAULT_DURATION
		local factor = if speed and speed > 0 then speed else 1
		local effectiveDuration = math.max(0.08, baseDuration / factor)

		local elapsed = 0
		while elapsed < effectiveDuration do
			local dt = RunService.Heartbeat:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / effectiveDuration, 0, 1)
			local eased = t * t * (3 - 2 * t)
			virtualInput:SendMousePosition(startPos:Lerp(endPos, eased))
		end
	end

	virtualInput:SendMousePosition(endPos)
	task.wait(timing.press)
	virtualInput:SendMouseButton(endPos, Enum.UserInputType.MouseButton1, false)
	task.wait(timing.release)
end

return dragAsync

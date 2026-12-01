local UserInputService = game:GetService("UserInputService")

-- Studio needs a moment between input events to dispatch each one. These gaps
-- worked for Foundation's buttons and checkboxes in Studio 0.749.
local MOVE_DELAY = 0.1
local PRESS_DELAY = 0.08
local RELEASE_DELAY = 0.15

-- How long to wait for the target to be laid out before giving up.
local LAYOUT_TIMEOUT = 2

--[[
	Studio lays out GUI between frames, so an element React just rendered has
	no position or size yet, and one inside an automatically sized parent can
	move for a few frames after that. A click aimed before then lands somewhere
	else. This waits until the target has a size and has stayed in the same
	place for a frame.
]]
local function waitForStableBounds(target: GuiObject)
	local elapsed = 0
	local lastPosition = target.AbsolutePosition
	local lastSize = target.AbsoluteSize

	while true do
		elapsed += task.wait()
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
	Clicks the center of a GuiObject inside a plugin widget with real input.
	Studio decides what the click lands on, as it would for a person's mouse,
	so a covered, hidden, or clipped element doesn't receive it.

	The mouse moves to the point first, so the element passes through its hover
	state before the press.
]]
local function clickAsync(widget: DockWidgetPluginGui, target: GuiObject)
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	if not virtualInput then
		error("Studio can't send virtual input here")
	end

	waitForStableBounds(target)

	-- Positions sent to a widget are measured from its top-left corner.
	local position = target.AbsolutePosition - widget.AbsolutePosition + target.AbsoluteSize / 2

	virtualInput:SendMousePosition(position)
	task.wait(MOVE_DELAY)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
	task.wait(PRESS_DELAY)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
	task.wait(RELEASE_DELAY)
end

return clickAsync

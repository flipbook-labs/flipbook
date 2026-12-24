local RunService = game:GetService("RunService")

local computeScrollDelta = require("@root/input/computeScrollDelta")

local MAX_SCROLL_PASSES = 5
local LAYOUT_TIMEOUT = 2

local function waitForLaidOut(target: GuiObject, isCancelled: (() -> boolean)?): boolean
	if isCancelled and isCancelled() then
		return false
	end

	local elapsed = 0
	local lastPosition = target.AbsolutePosition
	local lastSize = target.AbsoluteSize

	while true do
		if isCancelled and isCancelled() then
			return false
		end
		local isSized = target.AbsoluteSize.X > 0 and target.AbsoluteSize.Y > 0
		if isSized and elapsed > 0 and target.AbsolutePosition == lastPosition and target.AbsoluteSize == lastSize then
			return true
		end
		if elapsed > LAYOUT_TIMEOUT then
			return true
		end
		lastPosition = target.AbsolutePosition
		lastSize = target.AbsoluteSize
		elapsed += RunService.Heartbeat:Wait()
	end
end

--[[
	Scrolls every ScrollingFrame above `target`, innermost first, so `target`
	sits clearly inside each visible window before virtual input clicks it.
]]
local function scrollIntoView(target: GuiObject, isCancelled: (() -> boolean)?)
	if not waitForLaidOut(target, isCancelled) then
		return
	end

	local didScroll = false
	local scrollingFrame = target:FindFirstAncestorWhichIsA("ScrollingFrame")

	while scrollingFrame do
		for _ = 1, MAX_SCROLL_PASSES do
			if isCancelled and isCancelled() then
				return
			end
			local delta = Vector2.new(
				computeScrollDelta(
					target.AbsolutePosition.X,
					target.AbsoluteSize.X,
					scrollingFrame.AbsolutePosition.X,
					scrollingFrame.AbsoluteWindowSize.X
				),
				computeScrollDelta(
					target.AbsolutePosition.Y,
					target.AbsoluteSize.Y,
					scrollingFrame.AbsolutePosition.Y,
					scrollingFrame.AbsoluteWindowSize.Y
				)
			)

			if delta.Magnitude <= 1 then
				break
			end

			local previousCanvasPosition = scrollingFrame.CanvasPosition
			scrollingFrame.CanvasPosition = previousCanvasPosition + delta
			if (scrollingFrame.CanvasPosition - previousCanvasPosition).Magnitude <= 0.5 then
				break
			end

			didScroll = true
			RunService.Heartbeat:Wait()
		end

		scrollingFrame = scrollingFrame:FindFirstAncestorWhichIsA("ScrollingFrame")
	end

	if didScroll and not (isCancelled and isCancelled()) then
		RunService.Heartbeat:Wait()
	end
end

return scrollIntoView

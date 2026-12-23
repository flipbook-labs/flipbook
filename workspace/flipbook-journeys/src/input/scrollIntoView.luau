local RunService = game:GetService("RunService")

-- Margin kept inside the scroll window when the window is tall/wide enough, so
-- scrolled rows do not sit flush against a clipped edge.
local SCROLL_MARGIN = 12

local function getScrollDelta(start: number, size: number, windowStart: number, windowSize: number): number
	local margin = if windowSize > size + SCROLL_MARGIN * 2 then SCROLL_MARGIN else 0
	local offset = start - windowStart
	if offset < margin then
		return offset - margin
	elseif offset + size > windowSize - margin then
		-- A target larger than the window aligns with the window's start.
		return math.min(offset, offset + size - (windowSize - margin))
	end
	return 0
end

--[[
	Scrolls every ScrollingFrame above `target`, innermost first, so `target`
	sits inside each visible window before virtual input clicks it.
]]
local function scrollIntoView(target: GuiObject)
	local didScroll = false
	local scrollingFrame = target:FindFirstAncestorWhichIsA("ScrollingFrame")

	while scrollingFrame do
		local delta = Vector2.new(
			getScrollDelta(
				target.AbsolutePosition.X,
				target.AbsoluteSize.X,
				scrollingFrame.AbsolutePosition.X,
				scrollingFrame.AbsoluteWindowSize.X
			),
			getScrollDelta(
				target.AbsolutePosition.Y,
				target.AbsoluteSize.Y,
				scrollingFrame.AbsolutePosition.Y,
				scrollingFrame.AbsoluteWindowSize.Y
			)
		)

		if delta.Magnitude > 0 then
			scrollingFrame.CanvasPosition += delta
			didScroll = true
			RunService.Heartbeat:Wait()
		end

		scrollingFrame = scrollingFrame:FindFirstAncestorWhichIsA("ScrollingFrame")
	end

	if didScroll then
		RunService.Heartbeat:Wait()
	end
end

return scrollIntoView

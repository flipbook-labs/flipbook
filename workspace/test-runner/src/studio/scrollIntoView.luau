-- How far a ScrollingFrame's canvas must move along one axis to show the
-- span from `start` to `start + size` inside its window. A positive result
-- scrolls down or right.
local function getScrollDelta(start: number, size: number, windowStart: number, windowSize: number): number
	local offset = start - windowStart
	if offset < 0 then
		return offset
	elseif offset + size > windowSize then
		-- A target taller than the window lines up with the window's start.
		return math.min(offset, offset + size - windowSize)
	end
	return 0
end

--[[
	Scrolls every ScrollingFrame above a GuiObject, innermost first, so the
	object sits inside each one's window. A person scrolls a row into view
	before clicking it. A click aimed at a row below the fold would land
	outside the frame, or on whatever covers that spot.

	Studio moves the target on the next layout pass, so this waits a frame
	after scrolling.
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
			task.wait()
		end

		scrollingFrame = scrollingFrame:FindFirstAncestorWhichIsA("ScrollingFrame")
	end

	if didScroll then
		task.wait()
	end
end

return scrollIntoView

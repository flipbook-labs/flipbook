local SCROLL_MARGIN = 24

local function getScrollDelta(start: number, size: number, windowStart: number, windowSize: number): number
	local margin = math.min(SCROLL_MARGIN, math.max(0, (windowSize - size) / 2))
	local offset = start - windowStart
	if offset < margin then
		return offset - margin
	elseif offset + size > windowSize - margin then
		return math.min(offset - margin, offset + size - (windowSize - margin))
	end
	return 0
end

local function scrollIntoView(target: GuiObject, stage: Frame?)
	local didScroll = false
	local scrollingFrame = target:FindFirstAncestorWhichIsA("ScrollingFrame")

	while scrollingFrame do
		local windowStartX = scrollingFrame.AbsolutePosition.X
		local windowStartY = scrollingFrame.AbsolutePosition.Y
		local windowEndX = windowStartX + scrollingFrame.AbsoluteWindowSize.X
		local windowEndY = windowStartY + scrollingFrame.AbsoluteWindowSize.Y

		if stage then
			windowStartX = math.max(windowStartX, stage.AbsolutePosition.X)
			windowStartY = math.max(windowStartY, stage.AbsolutePosition.Y)
			windowEndX = math.min(windowEndX, stage.AbsolutePosition.X + stage.AbsoluteSize.X)
			windowEndY = math.min(windowEndY, stage.AbsolutePosition.Y + stage.AbsoluteSize.Y)
		end

		local delta = Vector2.new(
			getScrollDelta(
				target.AbsolutePosition.X,
				target.AbsoluteSize.X,
				windowStartX,
				math.max(0, windowEndX - windowStartX)
			),
			getScrollDelta(
				target.AbsolutePosition.Y,
				target.AbsoluteSize.Y,
				windowStartY,
				math.max(0, windowEndY - windowStartY)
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

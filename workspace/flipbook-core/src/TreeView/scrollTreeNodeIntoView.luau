local MAX_COMFORT_MARGIN = 96
local COMFORT_MARGIN_RATIO = 0.3
local MIN_MARGIN_SLACK = 48

local function computeVerticalScrollPosition(
	nodeTop: number,
	nodeHeight: number,
	windowTop: number,
	windowHeight: number,
	currentCanvasY: number,
	canvasHeight: number
): number?
	if windowHeight <= 0 or nodeHeight <= 0 then
		return nil
	end

	local slack = windowHeight - nodeHeight
	local offset = nodeTop - windowTop
	local margin = if slack >= MIN_MARGIN_SLACK
		then math.min(MAX_COMFORT_MARGIN, math.floor(slack * COMFORT_MARGIN_RATIO))
		else 0

	if slack > 0 and offset >= margin and offset + nodeHeight <= windowHeight - margin then
		return nil
	end

	local desiredDelta = if slack <= 0 then offset else offset - slack * 0.5
	local maxCanvasY = math.max(0, canvasHeight - windowHeight)
	local targetY = math.clamp(currentCanvasY + desiredDelta, 0, maxCanvasY)

	if math.abs(targetY - currentCanvasY) <= 1 then
		return nil
	end

	return targetY
end

local function scrollTreeNodeIntoView(node: GuiObject)
	local scrollingFrame = node:FindFirstAncestorWhichIsA("ScrollingFrame")
	if scrollingFrame == nil then
		return
	end

	local targetY = computeVerticalScrollPosition(
		node.AbsolutePosition.Y,
		node.AbsoluteSize.Y,
		scrollingFrame.AbsolutePosition.Y,
		scrollingFrame.AbsoluteWindowSize.Y,
		scrollingFrame.CanvasPosition.Y,
		scrollingFrame.AbsoluteCanvasSize.Y
	)

	if targetY ~= nil then
		scrollingFrame.CanvasPosition = Vector2.new(scrollingFrame.CanvasPosition.X, targetY)
	end
end

return {
	computeVerticalScrollPosition = computeVerticalScrollPosition,
	scrollTreeNodeIntoView = scrollTreeNodeIntoView,
}

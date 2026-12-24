-- Comfort margin kept inside the scroll window so scrolled targets sit
-- clearly in view rather than hugging a clipped edge or corner overlay.
local MAX_COMFORT_MARGIN = 96
local COMFORT_MARGIN_RATIO = 0.3
local MIN_MARGIN_SLACK = 48

local function computeScrollDelta(start: number, size: number, windowStart: number, windowSize: number): number
	if windowSize <= 0 or size <= 0 then
		return 0
	end

	local slack = windowSize - size
	local offset = start - windowStart

	if slack <= 0 then
		return offset
	end

	local margin = if slack >= MIN_MARGIN_SLACK
		then math.min(MAX_COMFORT_MARGIN, math.floor(slack * COMFORT_MARGIN_RATIO))
		else 0

	if offset >= margin and offset + size <= windowSize - margin then
		return 0
	end

	-- Center the target inside the scroll window once it falls outside the
	-- comfortable band, so surrounding rows stay visible above and below it.
	return offset - slack * 0.5
end

return computeScrollDelta

--[[
	Clamps a panel's desired size along one axis against its configured
	[minVal, maxVal] bounds and, when the parent size is known, preserves at
	least `minRemaining` pixels for sibling content without shrinking below
	`minVal`.
]]
local function clampPanelAxis(
	value: number,
	minVal: number,
	maxVal: number,
	parentVal: number?,
	minRemaining: number
): number
	local effectiveMax = maxVal
	if parentVal and parentVal > 0 and minRemaining > 0 then
		effectiveMax = math.min(effectiveMax, math.max(minVal, parentVal - minRemaining))
	end
	if effectiveMax < minVal then
		effectiveMax = minVal
	end
	return math.clamp(math.round(value), minVal, effectiveMax)
end

return clampPanelAxis

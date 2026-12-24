local types = require("@root/Inspector/types")

type BadgePlacement = types.BadgePlacement

local DEFAULT_BADGE_HEIGHT = 22
local DEFAULT_BADGE_GAP = 4
local RIGHT_EDGE_FLIP_THRESHOLD = 140

export type Options = {
	elementPosition: Vector2,
	elementSize: Vector2,
	containerSize: Vector2,
	badgeHeight: number?,
	badgeGap: number?,
}

local function computeBadgePlacement(options: Options): BadgePlacement
	local badgeHeight = options.badgeHeight or DEFAULT_BADGE_HEIGHT
	local badgeGap = options.badgeGap or DEFAULT_BADGE_GAP

	local maxX = math.max(badgeGap, options.containerSize.X - badgeGap)

	local fitsAbove = options.elementPosition.Y - badgeGap - badgeHeight >= 0
	local nameY: number
	local nameAnchorY: number
	if fitsAbove then
		nameY = options.elementPosition.Y - badgeGap
		nameAnchorY = 1
	else
		nameY = math.clamp(
			options.elementPosition.Y + badgeGap,
			badgeGap,
			math.max(badgeGap, options.containerSize.Y - badgeHeight)
		)
		nameAnchorY = 0
	end

	local shouldAnchorRight = options.containerSize.X - options.elementPosition.X < RIGHT_EDGE_FLIP_THRESHOLD
		and options.elementPosition.X + options.elementSize.X > RIGHT_EDGE_FLIP_THRESHOLD
	local nameX: number
	local nameAnchorX: number
	if shouldAnchorRight then
		nameX = math.clamp(options.elementPosition.X + options.elementSize.X, badgeGap, maxX)
		nameAnchorX = 1
	else
		nameX = math.clamp(options.elementPosition.X, badgeGap, maxX)
		nameAnchorX = 0
	end

	local elementBottom = options.elementPosition.Y + options.elementSize.Y
	local fitsBelow = elementBottom + badgeGap + badgeHeight <= options.containerSize.Y
	local dimensionsY: number
	local dimensionsAnchorY: number
	if fitsBelow then
		dimensionsY = elementBottom + badgeGap
		dimensionsAnchorY = 0
	else
		dimensionsY = math.clamp(
			elementBottom - badgeGap,
			badgeHeight + badgeGap,
			math.max(badgeHeight + badgeGap, options.containerSize.Y - badgeGap)
		)
		dimensionsAnchorY = 1
	end

	local dimensionsX = math.clamp(options.elementPosition.X + options.elementSize.X / 2, badgeGap, maxX)

	return {
		namePosition = UDim2.fromOffset(math.round(nameX), math.round(nameY)),
		nameAnchorPoint = Vector2.new(nameAnchorX, nameAnchorY),
		dimensionsPosition = UDim2.fromOffset(math.round(dimensionsX), math.round(dimensionsY)),
		dimensionsAnchorPoint = Vector2.new(0.5, dimensionsAnchorY),
	}
end

return computeBadgePlacement

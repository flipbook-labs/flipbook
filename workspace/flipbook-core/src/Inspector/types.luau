export type GuiBounds = {
	position: Vector2,
	size: Vector2,
	rotation: number,
}

export type HighlightVariant = "Hover" | "Selected"

export type BadgePlacement = {
	namePosition: UDim2,
	nameAnchorPoint: Vector2,
	dimensionsPosition: UDim2,
	dimensionsAnchorPoint: Vector2,
}

local HighlightVariant = table.freeze({
	Hover = "Hover" :: "Hover",
	Selected = "Selected" :: "Selected",
})

return {
	HighlightVariant = HighlightVariant,
}

local JestGlobals = require("@pkg/JestGlobals")

local computeBadgePlacement = require("./computeBadgePlacement")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("places name above and dimensions below when there is room on all sides", function()
	local placement = computeBadgePlacement({
		elementPosition = Vector2.new(100, 80),
		elementSize = Vector2.new(120, 40),
		containerSize = Vector2.new(500, 400),
		badgeHeight = 22,
		badgeGap = 4,
	})

	expect(placement.namePosition).toBe(UDim2.fromOffset(100, 76))
	expect(placement.nameAnchorPoint).toBe(Vector2.new(0, 1))
	expect(placement.dimensionsPosition).toBe(UDim2.fromOffset(160, 124))
	expect(placement.dimensionsAnchorPoint).toBe(Vector2.new(0.5, 0))
end)

test("flips name badge inside the top edge when there is no room above", function()
	local placement = computeBadgePlacement({
		elementPosition = Vector2.new(40, 10),
		elementSize = Vector2.new(120, 60),
		containerSize = Vector2.new(500, 400),
		badgeHeight = 22,
		badgeGap = 4,
	})

	expect(placement.namePosition).toBe(UDim2.fromOffset(40, 14))
	expect(placement.nameAnchorPoint).toBe(Vector2.new(0, 0))
end)

test("flips dimensions badge inside the bottom edge when there is no room below", function()
	local placement = computeBadgePlacement({
		elementPosition = Vector2.new(100, 350),
		elementSize = Vector2.new(120, 40),
		containerSize = Vector2.new(500, 400),
		badgeHeight = 22,
		badgeGap = 4,
	})

	expect(placement.dimensionsPosition).toBe(UDim2.fromOffset(160, 386))
	expect(placement.dimensionsAnchorPoint).toBe(Vector2.new(0.5, 1))
end)

test("anchors name badge to the right edge when element sits near the right border", function()
	local placement = computeBadgePlacement({
		elementPosition = Vector2.new(410, 100),
		elementSize = Vector2.new(80, 40),
		containerSize = Vector2.new(500, 400),
		badgeHeight = 22,
		badgeGap = 4,
	})

	expect(placement.namePosition).toBe(UDim2.fromOffset(490, 96))
	expect(placement.nameAnchorPoint).toBe(Vector2.new(1, 1))
end)

test("clamps badges inside container bounds when element extends past the edges", function()
	local placement = computeBadgePlacement({
		elementPosition = Vector2.new(-30, -20),
		elementSize = Vector2.new(200, 500),
		containerSize = Vector2.new(400, 300),
		badgeHeight = 22,
		badgeGap = 4,
	})

	expect(placement.namePosition).toBe(UDim2.fromOffset(4, 4))
	expect(placement.nameAnchorPoint).toBe(Vector2.new(0, 0))
	expect(placement.dimensionsPosition).toBe(UDim2.fromOffset(70, 296))
	expect(placement.dimensionsAnchorPoint).toBe(Vector2.new(0.5, 1))
end)

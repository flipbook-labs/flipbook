local JestGlobals = require("@pkg/JestGlobals")

local computeScrollDelta = require("@root/input/computeScrollDelta")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("returns 0 when the target is already inside the comfort band", function()
	-- Window [0, 500], target height 32, slack 468, comfort margin 96.
	expect(computeScrollDelta(200, 32, 0, 500)).toBe(0)
	expect(computeScrollDelta(100, 32, 0, 500)).toBe(0)
	expect(computeScrollDelta(360, 32, 0, 500)).toBe(0)
end)

test("centers the target when it sits near or past the bottom edge", function()
	-- Target starts at 440 in a [0, 500] window (inside the bottom 96px band).
	-- Centering puts offset at (500 - 32) / 2 = 234, so delta = 440 - 234 = 206.
	expect(computeScrollDelta(440, 32, 0, 500)).toBe(206)

	-- Target completely below the window.
	expect(computeScrollDelta(620, 32, 0, 500)).toBe(386)
end)

test("centers the target when it sits near or above the top edge", function()
	-- Target starts at 20 in a [0, 500] window (inside the top 96px band).
	-- Centering puts offset at 234, so delta = 20 - 234 = -214.
	expect(computeScrollDelta(20, 32, 0, 500)).toBe(-214)

	-- Target completely above the window.
	expect(computeScrollDelta(-60, 32, 0, 500)).toBe(-294)
end)

test("aligns a target larger than the scroll window to the window start", function()
	expect(computeScrollDelta(120, 600, 0, 400)).toBe(120)
	expect(computeScrollDelta(-40, 600, 0, 400)).toBe(-40)
end)

test("returns 0 when window or target has non-positive size", function()
	expect(computeScrollDelta(100, 0, 0, 500)).toBe(0)
	expect(computeScrollDelta(100, 32, 0, 0)).toBe(0)
end)

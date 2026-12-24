local JestGlobals = require("@pkg/JestGlobals")

local scrollTreeNodeIntoView = require("@root/TreeView/scrollTreeNodeIntoView")

local computeVerticalScrollPosition = scrollTreeNodeIntoView.computeVerticalScrollPosition
local expect = JestGlobals.expect
local test = JestGlobals.test

test("returns nil when the active node is already comfortably visible", function()
	local targetY = computeVerticalScrollPosition(220, 28, 0, 500, 100, 1200)
	expect(targetY).toBeNil()
end)

test("centers an active node that sits near or below the bottom edge", function()
	-- Node at y=460 (height 28) in [0, 500], currently scrolled to 100.
	-- Center offset = (500 - 28) / 2 = 236, delta = 460 - 236 = 224 -> targetY = 324.
	local targetY = computeVerticalScrollPosition(460, 28, 0, 500, 100, 1200)
	expect(targetY).toBe(324)
end)

test("clamps the scroll position to the scrollable canvas bounds", function()
	-- Canvas height 700 (including bottom overscroll) with 500px window -> maxCanvasY = 200.
	local targetY = computeVerticalScrollPosition(480, 28, 0, 500, 50, 700)
	expect(targetY).toBe(200)

	-- Already at top (0) when node is near the top edge -> clamped at 0, so nil.
	local atTop = computeVerticalScrollPosition(16, 28, 0, 500, 0, 700)
	expect(atTop).toBeNil()
end)

test("returns nil when window or node has zero height", function()
	expect(computeVerticalScrollPosition(200, 0, 0, 500, 0, 1000)).toBeNil()
	expect(computeVerticalScrollPosition(200, 28, 0, 0, 0, 1000)).toBeNil()
end)

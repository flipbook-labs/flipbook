local JestGlobals = require("@pkg/JestGlobals")

local waitUntil = require("./waitUntil")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("returns true immediately when the predicate already holds", function()
	local calls = 0
	local isReady = waitUntil(function()
		calls += 1
		return true
	end)

	expect(isReady).toBe(true)
	expect(calls).toBe(1)
end)

test("polls until the predicate becomes true", function()
	local calls = 0
	local isReady = waitUntil(function()
		calls += 1
		return calls >= 3
	end, {
		interval = 0.01,
		timeout = 1,
	})

	expect(isReady).toBe(true)
	expect(calls).toBe(3)
end)

test("returns false when the timeout expires before the predicate holds", function()
	local isReady = waitUntil(function()
		return false
	end, {
		interval = 0.01,
		timeout = 0.03,
	})

	expect(isReady).toBe(false)
end)

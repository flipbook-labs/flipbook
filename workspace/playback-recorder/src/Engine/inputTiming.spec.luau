local JestGlobals = require("@pkg/JestGlobals")

local inputTiming = require("@root/Engine/inputTiming")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("getInputTiming", function()
	test("returns base timing at 1x speed", function()
		local timing = inputTiming.getInputTiming(1, false)
		expect(timing.move).toBe(inputTiming.BASE.move)
		expect(timing.press).toBe(inputTiming.BASE.press)
		expect(timing.release).toBe(inputTiming.BASE.release)
		expect(timing.key).toBe(inputTiming.BASE.key)
	end)

	test("slows down proportionally below 1x", function()
		local timing = inputTiming.getInputTiming(0.5, false)
		expect(timing.move).toBeCloseTo(inputTiming.BASE.move * 2, 4)
		expect(timing.press).toBeCloseTo(inputTiming.BASE.press * 2, 4)
	end)

	test("clamps fast speeds to safe minimum floors", function()
		local timing = inputTiming.getInputTiming(100, false)
		expect(timing.move).toBe(inputTiming.MIN.move)
		expect(timing.press).toBe(inputTiming.MIN.press)
		expect(timing.release).toBe(inputTiming.MIN.release)
		expect(timing.key).toBe(inputTiming.MIN.key)
	end)

	test("returns minimum floors during fast-forward", function()
		local timing = inputTiming.getInputTiming(0.5, true)
		expect(timing.move).toBe(inputTiming.MIN.move)
		expect(timing.press).toBe(inputTiming.MIN.press)
		expect(timing.release).toBe(inputTiming.MIN.release)
		expect(timing.key).toBe(inputTiming.MIN.key)
	end)
end)

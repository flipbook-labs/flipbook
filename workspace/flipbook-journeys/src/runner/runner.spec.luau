local JestGlobals = require("@pkg/JestGlobals")

local createRunController = require("@root/runner/createRunController")
local normalizeJourney = require("@root/runner/normalizeJourney")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("normalizeJourney", function()
	test("wraps a shorthand play function with defaults", function()
		local function play() end
		local normalized = normalizeJourney(play)

		expect(normalized.startTime).toBe(0)
		expect(normalized.actions).toEqual({})
		expect(normalized.play).toBe(play)
	end)

	test("clamps negative startTime and preserves journey-scoped actions", function()
		local function reset() end
		local function play() end

		local normalized = normalizeJourney({
			startTime = -1,
			actions = { reset = reset },
			play = play,
		})

		expect(normalized.startTime).toBe(0)
		expect(normalized.actions.reset).toBe(reset)
		expect(normalized.play).toBe(play)
	end)
end)

describe("createRunController", function()
	test("tracks pause, resume, speed, cancel, and fast-forward targets", function()
		local pauseEvents: { boolean } = {}
		local controller = createRunController({
			speed = 2,
			fastForwardUntilStep = 3,
			pauseAfterStep = 3,
			onPauseChange = function(isPaused)
				table.insert(pauseEvents, isPaused)
			end,
		})

		expect(controller.getSpeed()).toBe(2)
		expect(controller.isFastForwarding(2)).toBe(true)
		expect(controller.isFastForwarding(3)).toBe(true)
		expect(controller.isFastForwarding(4)).toBe(false)
		expect(controller.shouldPauseAfter(3)).toBe(true)

		controller.pause()
		expect(controller.isPaused()).toBe(true)
		controller.resume()
		expect(controller.isPaused()).toBe(false)
		expect(pauseEvents).toEqual({ true, false })

		controller.clearPauseTarget()
		expect(controller.shouldPauseAfter(3)).toBe(false)
		expect(controller.isFastForwarding(2)).toBe(false)

		controller.cancel()
		expect(controller.isCancelled()).toBe(true)
	end)
end)

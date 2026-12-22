local JestGlobals = require("@pkg/JestGlobals")

local PlaybackMode = require("@root/runner/PlaybackMode")
local StepStatus = require("@root/runner/StepStatus")
local createRunController = require("@root/runner/createRunController")
local normalizeJourney = require("@root/runner/normalizeJourney")
local runJourney = require("@root/runner/runJourney")
local runStoryJourney = require("@root/runner/runStoryJourney")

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

describe("runJourney", function()
	test("reports Idle and Cancelled when cancelled during the final step", function()
		local host = Instance.new("Frame")
		local controller = createRunController({ fastForward = true })

		local result = runJourney(function(j)
			j.step("final step", function()
				controller.cancel()
			end)
		end, {
			widget = (host :: unknown) :: DockWidgetPluginGui,
			getRoots = function(): { Instance }
				return {
					host,
				}
			end,
			controller = controller,
		})

		expect(result.status).toBe(PlaybackMode.Idle)
		expect(#result.steps).toBe(1)
		expect(result.steps[1].status).toBe(StepStatus.Cancelled)

		host:Destroy()
	end)
end)

describe("runStoryJourney", function()
	test("cleans up its container when a Story throws during mounting", function()
		local host = Instance.new("Frame")
		local brokenStory = {
			name = "BrokenMount",
			story = function(props: { container: Instance })
				local leaked = Instance.new("Frame")
				leaked.Name = "LeakedUI"
				leaked.Parent = props.container
				error("boom during mount")
			end,
			journeys = {
				smoke = function() end,
			},
		}

		expect(function()
			runStoryJourney(brokenStory, "smoke", {
				widget = (host :: unknown) :: DockWidgetPluginGui,
			})
		end).toThrow("boom during mount")

		expect(host:FindFirstChild("StoryJourney_smoke")).toBeNil()
		expect(host:FindFirstChild("LeakedUI", true)).toBeNil()

		host:Destroy()
	end)
end)

local JestGlobals = require("@pkg/JestGlobals")

local PlaybackMode = require("@root/runner/PlaybackMode")
local StepStatus = require("@root/runner/StepStatus")
local clickAsync = require("@root/input/clickAsync")
local createRunController = require("@root/runner/createRunController")
local dragAsync = require("@root/input/dragAsync")
local normalizeJourney = require("@root/runner/normalizeJourney")
local pressKeyAsync = require("@root/input/pressKeyAsync")
local runJourney = require("@root/runner/runJourney")
local runStoryJourney = require("@root/runner/runStoryJourney")
local typeAsync = require("@root/input/typeAsync")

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

	test("latches cancellation when shouldCancel becomes true", function()
		local shouldStop = false
		local controller = createRunController({
			shouldCancel = function()
				return shouldStop
			end,
		})

		expect(controller.isCancelled()).toBe(false)

		shouldStop = true
		expect(controller.isCancelled()).toBe(true)

		-- Once cancelled, returning false later must not resume the run.
		shouldStop = false
		expect(controller.isCancelled()).toBe(true)
	end)
end)

describe("input cancellation", function()
	test("aborts input helpers immediately when already cancelled", function()
		local host = Instance.new("Frame")
		local button = Instance.new("TextButton")
		button.Parent = host
		local textBox = Instance.new("TextBox")
		textBox.Parent = host

		local alwaysCancelled = function()
			return true
		end

		expect(function()
			clickAsync((host :: unknown) :: DockWidgetPluginGui, button, {
				isCancelled = alwaysCancelled,
			})
			dragAsync((host :: unknown) :: DockWidgetPluginGui, button, Vector2.new(10, 0), {
				isCancelled = alwaysCancelled,
			})
			typeAsync((host :: unknown) :: DockWidgetPluginGui, textBox, "hello", {
				isCancelled = alwaysCancelled,
			})
			pressKeyAsync((host :: unknown) :: DockWidgetPluginGui, Enum.KeyCode.Return, {
				isCancelled = alwaysCancelled,
			})
		end).never.toThrow()

		host:Destroy()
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

	test("reports cleanup errors after destroying the container", function()
		local host = Instance.new("Frame")
		local brokenCleanupStory = {
			name = "BrokenCleanup",
			story = function(props: { container: Instance })
				local frame = Instance.new("Frame")
				frame.Name = "CleanupStoryFrame"
				frame.Parent = props.container
				return function()
					error("boom during cleanup")
				end
			end,
			journeys = {
				smoke = function() end,
			},
		}

		expect(function()
			runStoryJourney(brokenCleanupStory, "smoke", {
				widget = (host :: unknown) :: DockWidgetPluginGui,
			})
		end).toThrow("boom during cleanup")

		expect(host:FindFirstChild("StoryJourney_smoke")).toBeNil()
		expect(host:FindFirstChild("CleanupStoryFrame", true)).toBeNil()

		host:Destroy()
	end)

	test("migrates legacy array controls so their defaults are preserved", function()
		local host = Instance.new("Frame")
		local observedFonts: { unknown } = {}

		local legacyStory = {
			name = "LegacyControlsStory",
			controls = {
				font = { Enum.Font.BuilderSans, Enum.Font.BuilderSansBold },
			},
			story = function(props: { container: Instance, controls: { font: unknown } })
				table.insert(observedFonts, props.controls.font)
				local label = Instance.new("TextLabel")
				label.Text = tostring(props.controls.font)
				label.Parent = props.container
				return function()
					label:Destroy()
				end
			end,
			journeys = {
				checkDefault = function(j)
					j.expectText(tostring(Enum.Font.BuilderSans))
					j.setControl("font", Enum.Font.BuilderSansBold)
					j.expectText(tostring(Enum.Font.BuilderSansBold))
				end,
			},
		}

		local result = runStoryJourney(legacyStory, "checkDefault", {
			widget = (host :: unknown) :: DockWidgetPluginGui,
		})

		expect(result.status).toBe(PlaybackMode.Completed)
		expect(observedFonts[1]).toBe(Enum.Font.BuilderSans)
		expect(observedFonts[2]).toBe(Enum.Font.BuilderSansBold)

		host:Destroy()
	end)

	test("finds GuiObjects mounted directly under widget as overlay siblings", function()
		local host = Instance.new("Frame")
		local overlayButton: TextButton? = nil

		local overlayStory = {
			name = "DirectOverlayStory",
			story = function(props: { container: Instance, widget: Instance })
				local button = Instance.new("TextButton")
				button.Name = "FloatingOverlay"
				button.Text = "Close Overlay"
				button.Parent = props.widget
				overlayButton = button

				return function()
					button:Destroy()
				end
			end,
			journeys = {
				findDirectOverlay = function(j)
					j.expectVisible("#FloatingOverlay")
					j.expectText("Close Overlay", "TextButton")
					expect(#j.query("#FloatingOverlay")).toBe(1)
				end,
			},
		}

		local result = runStoryJourney(overlayStory, "findDirectOverlay", {
			widget = (host :: unknown) :: DockWidgetPluginGui,
		})

		expect(result.status).toBe(PlaybackMode.Completed)
		expect(overlayButton and overlayButton.Parent).toBeNil()

		host:Destroy()
	end)
end)

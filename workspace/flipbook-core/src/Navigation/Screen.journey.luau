local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local shouldSettingsThrow = false

-- Required in beforeEach, after SettingsView is mocked.
local mountJourney: typeof(require("@workspace/test-runner/src/studio/mountJourney"))

local currentJourney: typeof(mountJourney())?
local journey: typeof(mountJourney())

beforeEach(function()
	shouldSettingsThrow = false
	currentJourney = nil

	jest.mock(script.Parent.Parent.UserSettings.SettingsView, function()
		return function()
			if shouldSettingsThrow then
				error("Simulated settings screen error", 0)
			end
			return React.createElement("Frame", {
				Name = "MockSettingsView",
			})
		end
	end)

	mountJourney = require("@workspace/test-runner/src/studio/mountJourney")

	local mounted = mountJourney()
	currentJourney = mounted
	journey = mounted
end)

afterEach(function()
	if currentJourney then
		local mounted = currentJourney
		currentJourney = nil
		mounted.destroy()
	end
end)

test("keeps the sidebar working after a screen error and recovers on another selection", function()
	journey.clickText("Example Storybook")
	journey.clickText("Functional")
	journey.waitForText("Functional Story", "TextLabel")
	task.wait(0.4)

	shouldSettingsThrow = true
	journey.click('#SupportCluster >> TextLabel[Text = "gear"]')
	journey.waitForText("Failed to load story", "TextLabel")
	expect(journey.hasText("Example Storybook")).toBe(true)
	task.wait(0.8)

	journey.clickText("Button")
	journey.waitForText("Click me", "TextButton")
	expect(journey.hasText("Failed to load story", "TextLabel")).toBe(false)
	task.wait(0.6)
end)

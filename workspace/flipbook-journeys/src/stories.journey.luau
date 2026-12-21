local JestGlobals = require("@pkg/JestGlobals")

local mountJourney = require("@workspace/test-runner/src/studio/mountJourney")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local currentJourney: mountJourney.Journey?
local journey: mountJourney.Journey

beforeEach(function()
	currentJourney = nil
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

test("open a Story from the sidebar", function()
	journey.clickText("Example Storybook")
	journey.clickText("Functional")

	journey.waitForText("Functional Story", "TextLabel")
	expect(journey.hasText("Select a story to preview it")).toBe(false)
end)

test("change a control and see the Story update", function()
	journey.clickText("Example Storybook")
	journey.clickText("Functional")
	journey.waitForText("Functional Story", "TextLabel")

	journey.typeInto("Enter text...", "Hello from a journey")

	journey.waitForText("Hello from a journey", "TextLabel")
	expect(journey.hasText("Functional Story", "TextLabel")).toBe(false)
end)

test("search the sidebar and open the match", function()
	expect(journey.hasText("FlipbookCore")).toBe(true)

	journey.typeInto("Search...", "Functional")

	journey.clickText("Functional")
	journey.waitForText("Functional Story", "TextLabel")
	expect(journey.hasText("FlipbookCore")).toBe(false)
end)

test("play a Story journey from the Journeys tab", function()
	journey.clickText("Example Storybook")
	journey.clickText("JourneyDemo")
	journey.waitForText("Hello, Guest!", "TextLabel")

	journey.clickText("Journeys (2)")
	journey.clickText("Play")

	journey.waitForText("Hello, Flipbook!", "TextLabel")
	journey.waitForText("Count: 0", "TextLabel")
	journey.waitForText("Replay")
end)

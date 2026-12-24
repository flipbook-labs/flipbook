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

test("play, pause, resume, replay, speed, To here, Stop, tab persistence, and viewport gating", function()
	journey.clickText("Example Storybook")
	journey.clickText("JourneyDemo")
	journey.waitForText("Hello, Guest!", "TextLabel")

	journey.clickText("Journeys (2)")

	-- Start at 0.5x so the initial wait lets us pause mid-run, then switch to 2x and resume.
	journey.clickText("0.5x")
	journey.clickText("Play")
	journey.waitForText("Pause")
	journey.clickText("Pause")
	journey.waitForText("Paused", "TextLabel")
	journey.clickText("2x")
	journey.clickText("Resume")

	journey.waitForText("Hello, Flipbook!", "TextLabel")
	journey.waitForText("Count: 0", "TextLabel")
	journey.waitForText("Replay")

	-- Switching to Controls and back keeps the completed run and step list.
	journey.click('#TabsWrapper >> TextLabel[Text = "Controls"]')
	journey.waitForText("defaultGreeting")
	journey.click('#TabsWrapper >> TextLabel[Text = "Journeys (2)"]')
	journey.waitForText("Replay")

	-- Replay resets the Story and completes cleanly again.
	journey.clickText("Replay")
	journey.waitForText("Hello, Flipbook!", "TextLabel")
	journey.waitForText("Count: 0", "TextLabel")
	journey.waitForText("Replay")

	-- Fast-forward "To here" pauses right after step 2 ("Count: 1"), and Stop
	-- cancels the run and resets Story state and controls.
	journey.click("#Step_2 >> #PlayToHere")
	journey.waitForText("Paused", "TextLabel")
	journey.waitForText("Count: 1", "TextLabel")
	journey.clickText("Stop")
	journey.waitForText("Play")
	journey.waitForText("Count: 0", "TextLabel")

	-- Preview in Viewport cancels an active run immediately and disables playback
	-- so virtual clicks never target the plugin widget.
	journey.clickText("0.5x")
	journey.clickText("Play")
	journey.waitForText("Pause")
	journey.click('#Views >> TextLabel[Text = "eye"]')
	journey.waitForText("Journey playback is unavailable while Preview in Viewport is active.", "TextLabel")
	journey.waitForTextGone("Pause")
	journey.click('#Views >> TextLabel[Text = "eye"]')
	journey.waitForTextGone("Journey playback is unavailable while Preview in Viewport is active.", "TextLabel")
	journey.waitForText("Play")
end)

local JestGlobals = require("@pkg/JestGlobals")

local createJourneyFixtures = require("./createJourneyFixtures")
local mountJourney = require("./mountJourney")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

-- These journeys type into modules one character at a time through the
-- script editor, the way someone editing in Studio changes a Story.

local journey: mountJourney.Journey
local fixtures: createJourneyFixtures.JourneyFixtures

--[[
	Storyteller 1.16.0 misses Storybooks added between one app unmounting and
	the next mounting, so only the first journey here finds its Storybook.
	The rest run once Flipbook picks up the fix in
	https://github.com/flipbook-labs/storyteller/pull/255.
]]
local testAfterStorytellerFix = test.skip

-- The first line gives a journey somewhere to type before any code.
local STORY_TEMPLATE = [[
-- A Story for journeys to edit
return {
	story = function(parent, _props)
		local label = Instance.new("TextLabel")
		label.Text = %s
		label.Size = UDim2.fromOffset(240, 40)
		label.Parent = parent
		return function()
			label:Destroy()
		end
	end,
}
]]

local function storySource(textExpression: string): string
	return STORY_TEMPLATE:format(textExpression)
end

-- Each journey names its Storybook, so it can't be confused with one an
-- earlier journey removed.
local function openEditedStory(storybookName: string)
	journey = mountJourney()
	journey.clickText(storybookName)
	journey.clickText("Edited")
end

-- Each journey adds its modules to these fixtures before it mounts the app,
-- so the app finds them when it starts.
beforeEach(function()
	fixtures = createJourneyFixtures()
end)

afterEach(function()
	journey.destroy()
	fixtures.destroy()
end)

test("typing in a Story's source updates it as you go", function()
	local storybook = fixtures.addStorybook("Typing Storybook")
	local story = fixtures.addModule(storybook, "Edited.story", storySource(`"Typed"`))
	openEditedStory("Typing Storybook")
	journey.waitForText("Typed", "TextLabel")

	fixtures.typeIntoSource(story, `"Typed`, " live")

	journey.waitForText("Typed live", "TextLabel")
	expect(journey.hasText("Flipbook ran into a problem")).toBe(false)
end)

testAfterStorytellerFix("a Story that stops loading mid-edit shows a problem until it loads again", function()
	local storybook = fixtures.addStorybook("Problem Storybook")
	local story = fixtures.addModule(storybook, "Edited.story", storySource(`"Still here"`))
	openEditedStory("Problem Storybook")
	journey.waitForText("Still here", "TextLabel")

	-- Halfway through typing a line, the source doesn't parse.
	fixtures.typeIntoSource(story, "-- A Story for journeys to edit\n", "local count = ")

	journey.waitForTestId("story-problem-notice")
	expect(journey.hasText("Still here", "TextLabel")).toBe(true)
	expect(journey.hasText("Flipbook ran into a problem")).toBe(false)

	fixtures.typeIntoSource(story, "local count = ", "1\n")

	journey.waitForTestIdGone("story-problem-notice")
	expect(journey.hasText("Still here", "TextLabel")).toBe(true)
end)

testAfterStorytellerFix("typing in a module the Story requires updates the Story", function()
	local storybook = fixtures.addStorybook("Component Storybook")
	local greeting = fixtures.addModule(storybook, "Greeting", `return "Hello from a component"`)
	fixtures.addModule(storybook, "Edited.story", storySource("require(script.Parent.Greeting)"))
	openEditedStory("Component Storybook")
	journey.waitForText("Hello from a component", "TextLabel")

	fixtures.typeIntoSource(greeting, "Hello from a", " typed")

	journey.waitForText("Hello from a typed component", "TextLabel")
	expect(journey.hasText("Flipbook ran into a problem")).toBe(false)
end)

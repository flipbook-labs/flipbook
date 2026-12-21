local JestGlobals = require("@pkg/JestGlobals")

local createJourneyFixtures = require("./createJourneyFixtures")
local mountJourney = require("./mountJourney")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

-- These journeys add, replace, and remove whole modules while Flipbook is
-- open, the way a Rojo sync changes the place.

local currentJourney: mountJourney.Journey?
local currentFixtures: createJourneyFixtures.JourneyFixtures?
local journey: mountJourney.Journey
local fixtures: createJourneyFixtures.JourneyFixtures

local STORY_TEMPLATE = [[
return {
	story = function(parent, _props)
		local label = Instance.new("TextLabel")
		label.Text = "%s"
		label.Size = UDim2.fromOffset(240, 40)
		label.Parent = parent
		return function()
			label:Destroy()
		end
	end,
}
]]

local function storySource(text: string): string
	return STORY_TEMPLATE:format(text)
end

--[[
	The sidebar builds a Storybook's Story rows once when it discovers the
	Storybook, so Stories added to or removed from an already-listed Storybook
	aren't reflected yet (#773).
]]
local testAfterSidebarFix = test.skip

local function startJourney()
	local mounted = mountJourney()
	currentJourney = mounted
	journey = mounted
end

beforeEach(function()
	currentJourney = nil
	local created = createJourneyFixtures()
	currentFixtures = created
	fixtures = created
end)

afterEach(function()
	local mounted = currentJourney
	currentJourney = nil
	local created = currentFixtures
	currentFixtures = nil

	local journeyDestroyed = true
	local journeyProblem: unknown = nil
	if mounted then
		journeyDestroyed, journeyProblem = pcall(mounted.destroy)
	end
	if created then
		created.destroy()
	end
	if not journeyDestroyed then
		error(journeyProblem, 0)
	end
end)

testAfterSidebarFix("a Storybook synced in while Flipbook is open can be opened", function()
	startJourney()
	local storybook = fixtures.addStorybook("Synced Storybook")
	local story = fixtures.addModule(storybook, "Synced.story", storySource("Hello from a sync"))
	journey.settle()

	journey.clickText("Synced Storybook")
	journey.clickText("Synced")
	journey.waitForText("Hello from a sync", "TextLabel")

	fixtures.addModule(storybook, "Later.story", storySource("Synced later"))
	journey.waitForText("Later")

	fixtures.replaceSource(story, storySource("Synced again"))
	journey.waitForText("Synced again", "TextLabel")
	expect(journey.hasText("Flipbook ran into a problem")).toBe(false)
end)

testAfterSidebarFix("removing the open Story leaves Flipbook working", function()
	local storybook = fixtures.addStorybook("Removed Story Storybook")
	local story = fixtures.addModule(storybook, "Synced.story", storySource("Hello from a sync"))
	startJourney()
	journey.clickText("Removed Story Storybook")
	journey.clickText("Synced")
	journey.waitForText("Hello from a sync", "TextLabel")

	story:Destroy()

	journey.waitForTextGone("Synced")
	journey.waitForTextGone("Hello from a sync", "TextLabel")
	expect(journey.hasText("Flipbook ran into a problem")).toBe(false)

	journey.clickText("Example Storybook")
	journey.clickText("Functional")
	journey.waitForText("Functional Story", "TextLabel")
end)

test("removing a whole Storybook takes it out of the sidebar", function()
	local storybook = fixtures.addStorybook("Removed Storybook")
	fixtures.addModule(storybook, "Synced.story", storySource("Hello from a sync"))
	startJourney()
	journey.clickText("Removed Storybook")
	journey.clickText("Synced")
	journey.waitForText("Hello from a sync", "TextLabel")

	storybook:Destroy()

	journey.waitForTextGone("Removed Storybook")
	journey.waitForTextGone("Hello from a sync", "TextLabel")
	expect(journey.hasText("Flipbook ran into a problem")).toBe(false)
end)

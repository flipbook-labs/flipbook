local ScriptEditorService = game:GetService("ScriptEditorService")

local JestGlobals = require("@pkg/JestGlobals")
local ReactRoblox = require("@pkg/ReactRoblox")

local clickAsync = require("@workspace/test-runner/src/studio/clickAsync")
local createJourneyFixtures = require("./createJourneyFixtures")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")
local mountJourney = require("./mountJourney")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local DOCUMENT_OPEN_TIMEOUT = 5

local currentJourney: mountJourney.Journey?
local currentFixtures: createJourneyFixtures.JourneyFixtures?
local openedModule: ModuleScript?

local STORY_SOURCE = [[
return {
	story = function(parent, _props)
		local label = Instance.new("TextLabel")
		label.Text = "View Source Story"
		label.Size = UDim2.fromOffset(240, 40)
		label.Parent = parent
		return function()
			label:Destroy()
		end
	end,
}
]]

beforeEach(function()
	currentJourney = nil
	openedModule = nil
	currentFixtures = createJourneyFixtures()
end)

afterEach(function()
	local moduleToClose = openedModule
	openedModule = nil
	if moduleToClose then
		local document = ScriptEditorService:FindScriptDocument(moduleToClose)
		if document then
			pcall(function()
				document:CloseAsync()
			end)
		end
	end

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

local function findSourceButton(): GuiObject
	local widget = getTestWidget()
	local root = widget:FindFirstChild("Journey")
	assert(root and root:IsA("Frame"), "expected mounted Journey container inside test widget")

	local views = root:FindFirstChild("Views", true)
	assert(views and views:IsA("GuiObject"), "expected Views container inside Topbar")

	for _, descendant in views:GetDescendants() do
		if descendant:IsA("TextLabel") and descendant.Text == "code" then
			return descendant
		end
	end
	error("expected View Source Code icon inside Views container")
end

test("clicking View Source Code opens the selected Story in the script editor", function()
	local fixtures = assert(currentFixtures)
	local storybook = fixtures.addStorybook("View Source Storybook")
	local storyModule = fixtures.addModule(storybook, "Sample.story", STORY_SOURCE)
	openedModule = storyModule

	local journey = mountJourney()
	currentJourney = journey

	journey.clickText("View Source Storybook")
	journey.clickText("Sample")
	journey.waitForText("View Source Story", "TextLabel")

	expect(ScriptEditorService:FindScriptDocument(storyModule)).toBeUndefined()

	local widget = getTestWidget()
	local sourceButton = findSourceButton()
	act(function()
		clickAsync(widget, sourceButton)
	end)

	local elapsed = 0
	local document = ScriptEditorService:FindScriptDocument(storyModule)
	while document == nil and elapsed < DOCUMENT_OPEN_TIMEOUT do
		act(function()
			elapsed += task.wait(0.05)
		end)
		document = ScriptEditorService:FindScriptDocument(storyModule)
	end

	expect(document).toBeDefined()
	if document then
		expect(document:GetScript()).toBe(storyModule)
	end

	act(function()
		task.wait(0.8)
	end)
end)

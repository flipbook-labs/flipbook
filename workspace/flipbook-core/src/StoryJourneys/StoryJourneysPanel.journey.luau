local RunService = game:GetService("RunService")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StoryJourneysPanel = require("./StoryJourneysPanel")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createUITestHost = require("@root/Testing/createUITestHost")

local AppMode = FlipbookRuntime.AppMode

type StoryJourneys = FlipbookJourneys.StoryJourneys
type UITestHost = createUITestHost.UITestHost

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local e = React.createElement

local host: UITestHost

beforeEach(function()
	host = createUITestHost()
end)

afterEach(function()
	host.destroy()
end)

local function isShown(instance: GuiObject): boolean
	local current: Instance? = instance
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

local function countRenderedText(pattern: string): number
	local matches = 0
	for _, descendant in host.screenGui:GetDescendants() do
		if
			(descendant:IsA("TextLabel") or descendant:IsA("TextButton") or descendant:IsA("TextBox"))
			and isShown(descendant)
			and descendant.Text:find(pattern, 1, true)
		then
			matches += 1
		end
	end
	return matches
end

local function waitUntil(predicate: () -> boolean)
	local elapsed = 0
	while not predicate() and elapsed < 3 do
		elapsed += RunService.Heartbeat:Wait()
	end
end

local function renderPanel(journeys: StoryJourneys)
	local plugin = MockPlugin.new()
	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = plugin,
	})

	host.render(e(ContextProviders, {
		plugin = plugin,
		overlayGui = host.screenGui,
		mode = AppMode.PluginWidget,
		store = store,
	}, {
		Panel = e(StoryJourneysPanel, {
			journeys = journeys,
			storyKey = "StoryUnderTest",
			onResetStory = function() end,
		}),
	}))
end

test("shows errors raised outside a recorded step after earlier steps passed", function()
	renderPanel({
		failsBetweenSteps = function(j)
			j.step("First step", function() end)
			error("boom between steps", 0)
		end,
	})

	local playButton = host.findButton("Play")
	assert(playButton, "expected Play button")
	host.click(playButton)

	waitUntil(function()
		return host.hasText("Failed")
	end)
	host.settle(2)

	expect(countRenderedText("1. First step")).toBe(1)
	expect(countRenderedText("boom between steps")).toBe(1)
end)

test("does not duplicate the failure message when a recorded step already displays it", function()
	renderPanel({
		failsInStep = function(j)
			j.step("Broken step", function()
				error("boom inside step", 0)
			end)
		end,
	})

	local playButton = host.findButton("Play")
	assert(playButton, "expected Play button")
	host.click(playButton)

	waitUntil(function()
		return host.hasText("Failed")
	end)
	host.settle(2)

	expect(countRenderedText("1. Broken step")).toBe(1)
	expect(countRenderedText("boom inside step")).toBe(1)
end)

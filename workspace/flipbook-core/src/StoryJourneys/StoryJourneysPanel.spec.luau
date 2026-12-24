local CoreGui = game:GetService("CoreGui")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local MockPlugin = require("@root/Testing/MockPlugin")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createFoundationStub = require("@root/Testing/createFoundationStub")

local AppMode = FlipbookRuntime.AppMode

type StoryJourneys = FlipbookJourneys.StoryJourneys

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local e = React.createElement

-- Required in beforeEach, after Foundation is mocked.
local ContextProviders: typeof(require("@root/Common/ContextProviders"))
local StoryJourneysPanel: typeof(require("./StoryJourneysPanel"))

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType
local currentOverlay: unknown

local fakeWidget = {
	IsA = function(_self: unknown, className: string): boolean
		return className == "DockWidgetPluginGui"
	end,
	GetChildren = function(_self: unknown): { Instance }
		return {}
	end,
}

beforeEach(function()
	currentOverlay = fakeWidget

	local components = table.clone(foundation.components)
	local hooks = table.clone(foundation.components.Hooks :: { [string]: unknown })
	hooks.useOverlay = function()
		return currentOverlay
	end
	components.Hooks = hooks

	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return components
	end)

	ContextProviders = require("@root/Common/ContextProviders")
	StoryJourneysPanel = require("./StoryJourneysPanel")

	container = Instance.new("Folder")
	container.Parent = CoreGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

local function countMountedText(pattern: string): number
	local matches = 0
	for _, textProps in foundation.getMountedProps("Text") do
		if typeof(textProps.Text) == "string" and textProps.Text:find(pattern, 1, true) then
			matches += 1
		end
	end
	return matches
end

local function findButton(text: string): typeof(foundation.getMountedProps("Button")[1])?
	for _, buttonProps in foundation.getMountedProps("Button") do
		if buttonProps.text == text then
			return buttonProps
		end
	end
	return nil
end

local function waitUntil(predicate: () -> boolean)
	local elapsed = 0
	while not predicate() and elapsed < 3 do
		act(function()
			task.wait(0.05)
		end)
		elapsed += 0.05
	end
end

local function renderPanel(journeys: StoryJourneys)
	local plugin = MockPlugin.new()
	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = plugin,
	})

	act(function()
		root:render(e(ContextProviders, {
			plugin = plugin,
			mode = AppMode.PluginWidget,
			store = store,
		}, {
			Panel = e(StoryJourneysPanel, {
				journeys = journeys,
				storyKey = "StoryUnderTest",
				onResetStory = function() end,
			}),
		}))
	end)
end

test("shows errors raised outside a recorded step after earlier steps passed", function()
	renderPanel({
		failsBetweenSteps = function(j)
			j.step("First step", function() end)
			error("boom between steps", 0)
		end,
	})

	local playButton = findButton("Play")
	assert(playButton, "expected Play button")
	act(function()
		playButton.onActivated()
	end)

	waitUntil(function()
		return countMountedText("Failed") > 0
	end)

	expect(countMountedText("1. First step")).toBe(1)
	expect(countMountedText("boom between steps")).toBe(1)
end)

test("does not duplicate the failure message when a recorded step already displays it", function()
	renderPanel({
		failsInStep = function(j)
			j.step("Broken step", function()
				error("boom inside step", 0)
			end)
		end,
	})

	local playButton = findButton("Play")
	assert(playButton, "expected Play button")
	act(function()
		playButton.onActivated()
	end)

	waitUntil(function()
		return countMountedText("Failed") > 0
	end)

	expect(countMountedText("1. Broken step")).toBe(1)
	expect(countMountedText("boom inside step")).toBe(1)
end)

test("enables Play when the overlay container moves from the viewport back to the widget", function()
	local ancestryChanged = Instance.new("BindableEvent")
	local hostWidget: unknown = nil
	local movableOverlay = {
		AncestryChanged = ancestryChanged.Event,
		IsA = function(_self: unknown, _className: string): boolean
			return false
		end,
		FindFirstAncestorWhichIsA = function(_self: unknown, className: string): unknown
			if className == "DockWidgetPluginGui" then
				return hostWidget
			end
			return nil
		end,
	}
	currentOverlay = movableOverlay

	renderPanel({
		sampleJourney = function(j)
			j.step("Sample step", function() end)
		end,
	})

	local playButton = findButton("Play")
	assert(playButton, "expected Play button")
	expect(playButton.isDisabled).toBe(true)

	act(function()
		hostWidget = fakeWidget
		ancestryChanged:Fire()
		task.wait()
	end)

	playButton = findButton("Play")
	assert(playButton, "expected Play button")
	expect(playButton.isDisabled).toBe(false)

	act(function()
		hostWidget = nil
		ancestryChanged:Fire()
		task.wait()
	end)

	playButton = findButton("Play")
	assert(playButton, "expected Play button")
	expect(playButton.isDisabled).toBe(true)

	ancestryChanged:Destroy()
end)

test("cancels an active journey without running later steps when moved to the viewport", function()
	local ancestryChanged = Instance.new("BindableEvent")
	local firstStepGate = Instance.new("BindableEvent")
	local hostWidget: unknown = fakeWidget
	local movableOverlay = {
		AncestryChanged = ancestryChanged.Event,
		IsA = function(_self: unknown, _className: string): boolean
			return false
		end,
		FindFirstAncestorWhichIsA = function(_self: unknown, className: string): unknown
			if className == "DockWidgetPluginGui" then
				return hostWidget
			end
			return nil
		end,
	}
	currentOverlay = movableOverlay

	local firstStepEntered = false
	local secondStepRan = false

	renderPanel({
		twoStepJourney = function(j)
			j.step("First step", function()
				firstStepEntered = true
				firstStepGate.Event:Wait()
			end)
			j.step("Second step", function()
				secondStepRan = true
			end)
		end,
	})

	local playButton = findButton("Play")
	assert(playButton, "expected Play button")
	expect(playButton.isDisabled).toBe(false)

	act(function()
		playButton.onActivated()
	end)

	waitUntil(function()
		return firstStepEntered
	end)
	expect(findButton("Stop")).never.toBeNil()

	act(function()
		hostWidget = nil
		ancestryChanged:Fire()
		task.wait()
	end)

	expect(findButton("Stop")).toBeNil()
	playButton = findButton("Play")
	assert(playButton, "expected Play button")
	expect(playButton.isDisabled).toBe(true)

	act(function()
		firstStepGate:Fire()
		task.wait(0.1)
	end)

	expect(secondStepRan).toBe(false)
	expect(countMountedText("Passed")).toBe(0)

	firstStepGate:Destroy()
	ancestryChanged:Destroy()
end)

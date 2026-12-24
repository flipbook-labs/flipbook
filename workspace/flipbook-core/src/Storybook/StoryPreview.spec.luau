local CoreGui = game:GetService("CoreGui")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local createFoundationStub = require("@root/Testing/createFoundationStub")

type LoadedStory = Storyteller.LoadedStory<unknown>
type Pluginlike = FlipbookRuntime.Pluginlike

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local act = ReactRoblox.act
local e = React.createElement

-- Required in beforeEach, after Foundation is mocked.
local ContextProviders: typeof(require("@root/Common/ContextProviders"))
local StoryControlsContext: typeof(require("@root/StoryControls/StoryControlsContext"))
local StoryPreview: typeof(require("./StoryPreview"))
local createFlipbookStore: typeof(require("@root/FlipbookStore/createFlipbookStore"))

local AppMode = FlipbookRuntime.AppMode

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType

local mockPlugin: Pluginlike = {
	GetSetting = function()
		return nil
	end,
	SetSetting = function() end,
} :: Pluginlike

beforeEach(function()
	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)

	ContextProviders = require("@root/Common/ContextProviders")
	StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
	StoryPreview = require("./StoryPreview")
	createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")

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

local function createManualStory(name: string, story: (container: Instance, props: unknown) -> (() -> ())?): LoadedStory
	return {
		id = name,
		name = name,
		story = story,
		source = Instance.new("ModuleScript"),
		storybook = {
			name = "Storybook",
			source = Instance.new("ModuleScript"),
			storyRoots = {},
		},
	} :: LoadedStory
end

local function renderPreview(story: LoadedStory, resetVersion: number?)
	act(function()
		root:render(e(ContextProviders, {
			plugin = mockPlugin,
		}, {
			App = e("Frame", {}, {
				Sibling = e("Frame"),
				Controls = e(StoryControlsContext.StoryControlsProvider, {}, {
					StoryPreview = e(StoryPreview, {
						story = story,
						resetVersion = resetVersion,
					}),
				}),
			}),
		}))
	end)
end

test("keeps the rest of Flipbook mounted when a Story's teardown throws", function()
	local brokenStory = createManualStory("Broken", function(storyContainer, _props)
		local frame = Instance.new("Frame")
		frame.Name = "BrokenStoryFrame"
		frame.Parent = storyContainer

		return function()
			error("teardown failed")
		end
	end)
	local nextStory = createManualStory("Next", function(storyContainer, _props)
		local frame = Instance.new("Frame")
		frame.Name = "NextStoryFrame"
		frame.Parent = storyContainer

		return nil
	end)

	renderPreview(brokenStory)
	expect(container:FindFirstChild("BrokenStoryFrame", true)).toBeDefined()

	expect(function()
		renderPreview(nextStory)
	end).never.toThrow()

	expect(container:FindFirstChild("Sibling", true)).toBeDefined()
end)

test("clears a Story error and retries rendering when resetVersion increments", function()
	local attempts = 0
	local flakyStory = createManualStory("Flaky", function(storyContainer, _props)
		attempts += 1
		if attempts == 1 then
			error("transient mount failure")
		end
		local frame = Instance.new("Frame")
		frame.Name = "RecoveredStoryFrame"
		frame.Parent = storyContainer
		return nil
	end)

	renderPreview(flakyStory, 0)
	expect(attempts).toBe(1)
	expect(container:FindFirstChild("RecoveredStoryFrame", true)).toBeNil()

	renderPreview(flakyStory, 1)
	expect(attempts).toBe(2)
	expect(container:FindFirstChild("RecoveredStoryFrame", true)).toBeDefined()
end)

test("mounts the inspector capture layer only while inspect mode is active", function()
	local story = createManualStory("Inspectable", function(storyContainer, _props)
		local frame = Instance.new("Frame")
		frame.Name = "InspectableFrame"
		frame.Parent = storyContainer
		return nil
	end)

	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = mockPlugin,
	})
	store.story.openStory(story.source, story.storybook)

	act(function()
		root:render(e(ContextProviders, {
			plugin = mockPlugin,
			store = store,
		}, {
			Controls = e(StoryControlsContext.StoryControlsProvider, {}, {
				StoryPreview = e(StoryPreview, {
					story = story,
				}),
			}),
		}))
	end)

	expect(container:FindFirstChild("InspectableFrame", true)).toBeDefined()
	expect(container:FindFirstChild("CaptureLayer", true)).toBeNil()

	act(function()
		store.story.setIsInspecting(true)
	end)
	expect(container:FindFirstChild("CaptureLayer", true)).toBeDefined()

	act(function()
		store.story.setIsInspecting(false)
	end)
	expect(container:FindFirstChild("CaptureLayer", true)).toBeNil()
end)

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
local StoryPreview = require("./StoryPreview")
local createUITestHost = require("@root/Testing/createUITestHost")

type LoadedStory = Storyteller.LoadedStory<unknown>
type UITestHost = createUITestHost.UITestHost

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local e = React.createElement

local host: UITestHost
local mockPlugin: typeof(MockPlugin.new())

beforeEach(function()
	mockPlugin = MockPlugin.new()
	host = createUITestHost()
end)

afterEach(function()
	host.destroy()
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
	host.render(e(ContextProviders, {
		plugin = mockPlugin,
		overlayGui = host.screenGui,
	}, {
		App = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
		}, {
			Sibling = e("Frame"),
			Controls = e(StoryControlsContext.StoryControlsProvider, {}, {
				StoryPreview = e(StoryPreview, {
					story = story,
					resetVersion = resetVersion,
				}),
			}),
		}),
	}))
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
	expect(host.container:FindFirstChild("BrokenStoryFrame", true)).toBeDefined()

	expect(function()
		renderPreview(nextStory)
	end).never.toThrow()

	expect(host.container:FindFirstChild("Sibling", true)).toBeDefined()
	expect(host.container:FindFirstChild("NextStoryFrame", true)).toBeDefined()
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
	expect(host.container:FindFirstChild("RecoveredStoryFrame", true)).toBeNil()
	expect(host.hasText("transient mount failure")).toBe(true)

	renderPreview(flakyStory, 1)
	expect(attempts).toBe(2)
	expect(host.container:FindFirstChild("RecoveredStoryFrame", true)).toBeDefined()
end)

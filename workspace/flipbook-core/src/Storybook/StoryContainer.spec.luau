local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local StoryContainer = require("./StoryContainer")

type ExtraStoryProps = Storyteller.ExtraStoryProps
type LoadedStory = Storyteller.LoadedStory<unknown>
type StoryControls = Storyteller.StoryControls

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local e = React.createElement

local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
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

test("mounts with initial controls and extraProps, updates when they change, and skips redundant re-renders", function()
	local mountCount = 0
	local observedLabels: { string } = {}
	local observedModes: { unknown } = {}

	local controlsSchema: Storyteller.StoryControlsSchema = {
		label = Storyteller.createStringControl("Initial"),
	}
	local story: LoadedStory = {
		id = "Stateful",
		name = "Stateful",
		controls = controlsSchema,
		source = Instance.new("ModuleScript"),
		storybook = {
			name = "Storybook",
			source = Instance.new("ModuleScript"),
			storyRoots = {},
		},
		story = function(target: Instance, props: Storyteller.StoryProps)
			mountCount += 1
			local controls = props.controls :: { label: string }
			table.insert(observedLabels, controls.label)
			table.insert(observedModes, props.colorMode)

			local label = Instance.new("TextLabel")
			label.Name = "StoryLabel"
			label.Text = controls.label
			label.Parent = target

			return function()
				label:Destroy()
			end
		end,
	}

	local controls1: StoryControls = { label = "First" }
	local extraProps1: ExtraStoryProps = { colorMode = "Dark" }

	act(function()
		root:render(e(StoryContainer, {
			story = story,
			controls = controls1,
			extraProps = extraProps1,
		}))
	end)

	expect(mountCount).toBe(1)
	expect(observedLabels).toEqual({ "First" })
	expect(observedModes).toEqual({ "Dark" })

	-- Re-rendering with the same prop references does not re-run the story.
	act(function()
		root:render(e(StoryContainer, {
			story = story,
			controls = controls1,
			extraProps = extraProps1,
		}))
	end)

	expect(mountCount).toBe(1)

	local controls2: StoryControls = { label = "Second" }
	act(function()
		root:render(e(StoryContainer, {
			story = story,
			controls = controls2,
			extraProps = extraProps1,
		}))
	end)

	expect(mountCount).toBe(2)
	expect(observedLabels).toEqual({ "First", "Second" })

	local extraProps2: ExtraStoryProps = { colorMode = "Light" }
	act(function()
		root:render(e(StoryContainer, {
			story = story,
			controls = controls2,
			extraProps = extraProps2,
		}))
	end)

	expect(mountCount).toBe(3)
	expect(observedModes).toEqual({ "Dark", "Dark", "Light" })

	act(function()
		root:unmount()
	end)
	expect(container:FindFirstChild("StoryLabel", true)).toBeNil()
end)

test("reports mount and update errors through onError", function()
	local reportedErrors: { string } = {}
	local shouldThrow = false

	local controlsSchema: Storyteller.StoryControlsSchema = {
		count = Storyteller.createNumberControl(1),
	}
	local story: LoadedStory = {
		id = "Failing",
		name = "Failing",
		controls = controlsSchema,
		source = Instance.new("ModuleScript"),
		storybook = {
			name = "Storybook",
			source = Instance.new("ModuleScript"),
			storyRoots = {},
		},
		story = function(target: Instance, _props: Storyteller.StoryProps)
			if shouldThrow then
				error("boom inside story")
			end
			local frame = Instance.new("Frame")
			frame.Parent = target
			return nil
		end,
	}

	local function onError(message: string)
		table.insert(reportedErrors, message)
	end

	local initialControls: StoryControls = { count = 1 }
	act(function()
		root:render(e(StoryContainer, {
			story = story,
			controls = initialControls,
			onError = onError,
		}))
	end)
	expect(#reportedErrors).toBe(0)

	shouldThrow = true
	local nextControls: StoryControls = { count = 2 }
	act(function()
		root:render(e(StoryContainer, {
			story = story,
			controls = nextControls,
			onError = onError,
		}))
	end)
	expect(#reportedErrors).toBe(1)
	local matchIndex = reportedErrors[1]:find("boom inside story", 1, true)
	expect(matchIndex).never.toBeNil()
end)

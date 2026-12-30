local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")
local Storyteller = require("@pkg/Storyteller")

local UiFramework = require("./UiFramework")
local createStarterStorybook = require("./createStarterStorybook")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local fixtureRoot: Folder

beforeEach(function()
	fixtureRoot = Instance.new("Folder")
	fixtureRoot.Name = "CreateStarterStorybookSpec"
	fixtureRoot.Parent = ReplicatedStorage
end)

afterEach(function()
	fixtureRoot:Destroy()
end)

test("creates a plain Luau starter storybook that loads and renders in Storyteller", function()
	local result = createStarterStorybook({
		parent = fixtureRoot,
		framework = UiFramework.Plain,
	})

	expect(result.folder.Parent).toBe(fixtureRoot)
	expect(result.folder.Name).toBe("StarterStorybook")
	expect(result.storybookModule.Parent).toBe(result.folder)
	expect(result.componentModule.Parent).toBe(result.folder)
	expect(result.storyModule.Parent).toBe(result.folder)

	local storybook = Storyteller.loadStorybookModule(result.storybookModule)
	expect(storybook.name).toBe("Starter")

	local story = Storyteller.loadStoryModule(result.storyModule, storybook)
	local container = Instance.new("Folder")
	local lifecycle = Storyteller.render(container, story)

	local renderedButton = container:FindFirstChild("StarterButton")
	expect(renderedButton).toBeDefined()
	assert(renderedButton and renderedButton:IsA("TextButton"), "expected rendered StarterButton TextButton")
	expect(renderedButton.Text).toBe("Click me")

	local updatedControls: Storyteller.StoryControls = {
		label = "Launch",
		isDisabled = true,
	}
	lifecycle.update(updatedControls)

	local updatedButton = container:FindFirstChild("StarterButton")
	assert(updatedButton and updatedButton:IsA("TextButton"), "expected updated StarterButton TextButton")
	expect(updatedButton.Text).toBe("Launch (Disabled)")

	lifecycle.unmount()
	container:Destroy()
end)

test("avoids overwriting an existing StarterStorybook folder", function()
	local first = createStarterStorybook({
		parent = fixtureRoot,
		framework = UiFramework.Plain,
	})
	local second = createStarterStorybook({
		parent = fixtureRoot,
		framework = UiFramework.Plain,
	})

	expect(first.folder.Name).toBe("StarterStorybook")
	expect(second.folder.Name).toBe("StarterStorybook2")
end)

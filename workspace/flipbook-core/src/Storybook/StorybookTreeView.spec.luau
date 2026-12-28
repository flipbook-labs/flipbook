local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StorybookTreeView = require("./StorybookTreeView")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")

local AppMode = FlipbookRuntime.AppMode

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local act = ReactRoblox.act
local e = React.createElement

local POLL_INTERVAL_SECONDS = 0.1
local POLL_TIMEOUT_SECONDS = 3

local container: Folder
local fixtureRoot: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = CoreGui
	fixtureRoot = Instance.new("Folder")
	fixtureRoot.Name = "StorybookTreeViewSpec"
	fixtureRoot.Parent = ReplicatedStorage
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	fixtureRoot:Destroy()
	container:Destroy()
end)

local function findTreeTitle(title: string): TextLabel?
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("TextLabel") and descendant.Name == "Title" and descendant.Text == title then
			return descendant
		end
	end
	return nil
end

local function waitUntil(predicate: () -> boolean)
	local elapsed = 0
	while not predicate() and elapsed < POLL_TIMEOUT_SECONDS do
		act(function()
			task.wait(POLL_INTERVAL_SECONDS)
		end)
		elapsed += POLL_INTERVAL_SECONDS
	end
end

local function renderTree(searchTerm: string)
	local plugin = MockPlugin.new()
	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = plugin,
	})

	act(function()
		root:render(e(ContextProviders, {
			plugin = plugin,
			store = store,
		}, {
			TreeView = e(StorybookTreeView, {
				searchTerm = searchTerm,
			}),
		}))
	end)
end

test("updates when a loaded storybook is added and removed", function()
	local storybookName = "GetterSpecStorybook"
	renderTree(storybookName)

	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = `{storybookName}.storybook`
	storybookModule.Source = string.format(
		[[
return {
	name = "%s",
	storyRoots = { script.Parent },
}
]],
		storybookName
	)
	storybookModule.Parent = fixtureRoot

	waitUntil(function()
		return findTreeTitle(storybookName) ~= nil
	end)
	expect(findTreeTitle(storybookName)).toBeDefined()

	storybookModule:Destroy()
	waitUntil(function()
		return findTreeTitle(storybookName) == nil
	end)
	expect(findTreeTitle(storybookName)).toBeUndefined()
end)

test("updates when an unavailable storybook is added and removed", function()
	local storybookName = "BrokenGetterSpecStorybook"
	renderTree(storybookName)

	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = `{storybookName}.storybook`
	storybookModule.Source = "return {"
	storybookModule.Parent = fixtureRoot

	waitUntil(function()
		return findTreeTitle(`{storybookName}.storybook`) ~= nil
	end)
	expect(findTreeTitle("Unavailable Storybooks")).toBeDefined()
	expect(findTreeTitle(`{storybookName}.storybook`)).toBeDefined()

	storybookModule:Destroy()
	waitUntil(function()
		return findTreeTitle(`{storybookName}.storybook`) == nil
	end)
	expect(findTreeTitle(`{storybookName}.storybook`)).toBeUndefined()
end)

test("updates when an orphaned story module is added and removed", function()
	local orphanName = "OrphanGetterSpec"
	renderTree(orphanName)

	local orphanStory = Instance.new("ModuleScript")
	orphanStory.Name = `{orphanName}.story`
	orphanStory.Source = [[
return {
	story = function()
		return Instance.new("Frame")
	end,
}
]]
	orphanStory.Parent = fixtureRoot

	waitUntil(function()
		return findTreeTitle(orphanName) ~= nil
	end)
	expect(findTreeTitle("Unknown Stories")).toBeDefined()
	expect(findTreeTitle(orphanName)).toBeDefined()

	orphanStory:Destroy()
	waitUntil(function()
		return findTreeTitle(orphanName) == nil
	end)
	expect(findTreeTitle(orphanName)).toBeUndefined()
end)

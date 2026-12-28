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
local dedent = require("@root/Testing/dedent")
local waitUntil = require("@root/Testing/waitUntil")

local AppMode = FlipbookRuntime.AppMode

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local act = ReactRoblox.act
local e = React.createElement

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
	local selector = `TextLabel#Title[Text = "{storybookName}"]`
	renderTree(storybookName)

	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = `{storybookName}.storybook`
	storybookModule.Source = dedent(string.format(
		[[
			return {
				name = "%s",
				storyRoots = { script.Parent },
			}
		]],
		storybookName
	))
	storybookModule.Parent = fixtureRoot

	waitUntil(function()
		return #container:QueryDescendants(selector) > 0
	end)
	expect(#container:QueryDescendants(selector)).toBe(1)

	storybookModule:Destroy()
	waitUntil(function()
		return #container:QueryDescendants(selector) == 0
	end)
	expect(#container:QueryDescendants(selector)).toBe(0)
end)

test("updates when an unavailable storybook is added and removed", function()
	local storybookName = "BrokenGetterSpecStorybook"
	local storybookSelector = `TextLabel#Title[Text = "{storybookName}.storybook"]`
	local groupSelector = 'TextLabel#Title[Text = "Unavailable Storybooks"]'
	renderTree(storybookName)

	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = `{storybookName}.storybook`
	storybookModule.Source = "return {"
	storybookModule.Parent = fixtureRoot

	waitUntil(function()
		return #container:QueryDescendants(storybookSelector) > 0
	end)
	expect(#container:QueryDescendants(groupSelector)).toBe(1)
	expect(#container:QueryDescendants(storybookSelector)).toBe(1)

	storybookModule:Destroy()
	waitUntil(function()
		return #container:QueryDescendants(storybookSelector) == 0
	end)
	expect(#container:QueryDescendants(storybookSelector)).toBe(0)
end)

test("updates when an orphaned story module is added and removed", function()
	local orphanName = "OrphanGetterSpec"
	local orphanSelector = `TextLabel#Title[Text = "{orphanName}"]`
	local groupSelector = 'TextLabel#Title[Text = "Unknown Stories"]'
	renderTree(orphanName)

	local orphanStory = Instance.new("ModuleScript")
	orphanStory.Name = `{orphanName}.story`
	orphanStory.Source = dedent([[
		return {
			story = function()
				return Instance.new("Frame")
			end,
		}
	]])
	orphanStory.Parent = fixtureRoot

	waitUntil(function()
		return #container:QueryDescendants(orphanSelector) > 0
	end)
	expect(#container:QueryDescendants(groupSelector)).toBe(1)
	expect(#container:QueryDescendants(orphanSelector)).toBe(1)

	orphanStory:Destroy()
	waitUntil(function()
		return #container:QueryDescendants(orphanSelector) == 0
	end)
	expect(#container:QueryDescendants(orphanSelector)).toBe(0)
end)

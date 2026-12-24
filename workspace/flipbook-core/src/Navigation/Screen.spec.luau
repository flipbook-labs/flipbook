local CoreGui = game:GetService("CoreGui")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local MockPlugin = require("@root/Testing/MockPlugin")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createFoundationStub = require("@root/Testing/createFoundationStub")

type AppMode = FlipbookRuntime.AppMode

local AppMode = FlipbookRuntime.AppMode

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local openedScripts: { Instance } = {}
local shouldAboutThrow = false
local shouldStoryViewThrow = false

-- Required in beforeEach, after Foundation and PluginStore are mocked.
local Screen: typeof(require("./Screen"))

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	openedScripts = {}
	shouldAboutThrow = false
	shouldStoryViewThrow = false

	local fakePlugin = MockPlugin.new()
	fakePlugin.OpenScript = function(_self, scriptToOpen: LuaSourceContainer)
		table.insert(openedScripts, scriptToOpen)
	end

	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)
	jest.mock(script.Parent.Parent.Plugin.PluginStore, function()
		return {
			get = function()
				return {
					getPlugin = function()
						return fakePlugin
					end,
				}
			end,
		}
	end)
	jest.mock(script.Parent.Parent.About.AboutView, function()
		return function()
			if shouldAboutThrow then
				error("about screen crashed", 0)
			end
			return React.createElement("Frame", {
				Name = "MockAboutView",
			})
		end
	end)
	jest.mock(script.Parent.Parent.UserSettings.SettingsView, function()
		return function()
			return React.createElement("Frame", {
				Name = "MockSettingsView",
			})
		end
	end)
	jest.mock(script.Parent.Parent.Storybook.StoryView, function()
		return function()
			if shouldStoryViewThrow then
				error("story view crashed", 0)
			end
			return React.createElement("Frame", {
				Name = "MockStoryView",
			})
		end
	end)

	Screen = require("./Screen")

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

local function findButton(text: string): typeof(foundation.getMountedProps("Button")[1])?
	for _, buttonProps in foundation.getMountedProps("Button") do
		if buttonProps.text == text then
			return buttonProps
		end
	end
	return nil
end

local function hasMountedText(text: string): boolean
	for _, textProps in foundation.getMountedProps("Text") do
		if textProps.Text == text then
			return true
		end
	end
	return false
end

local function hasMountedTextMatching(pattern: string): boolean
	for _, textProps in foundation.getMountedProps("Text") do
		if typeof(textProps.Text) == "string" and textProps.Text:find(pattern, 1, true) ~= nil then
			return true
		end
	end
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("TextBox") and descendant.Text:find(pattern, 1, true) ~= nil then
			return true
		end
	end
	return false
end

local function renderUnavailableStorybook(mode: AppMode): ModuleScript
	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = "Broken.storybook"
	storybookModule.Source = 'return { name = "Broken" }'
	storybookModule.Parent = container

	local plugin = MockPlugin.new()
	local store = createFlipbookStore({
		mode = mode,
		plugin = plugin,
	})
	store.story.showUnavailableStorybook({
		problem = 'missing required field "storyRoots"',
		storybook = {
			name = "Broken",
			storyRoots = {},
			source = storybookModule,
		},
	})

	act(function()
		root:render(React.createElement(FlipbookStoreContext.Provider, {
			store = store,
		}, {
			Screen = React.createElement(Screen),
		}))
	end)

	return storybookModule
end

test("shows a working script button for unavailable storybooks in plugin mode", function()
	local storybookModule = renderUnavailableStorybook(AppMode.PluginWidget)

	expect(hasMountedText("Failed to load Broken")).toBe(true)
	local openButton = findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	act(function()
		openButton.onActivated()
	end)

	expect(openedScripts).toEqual({ storybookModule })
end)

test("hides the script button for unavailable storybooks in embedded mode", function()
	renderUnavailableStorybook(AppMode.EmbeddedClient)

	expect(hasMountedText("Failed to load Broken")).toBe(true)
	expect(findButton("Open in Script Editor")).toBeNil()
end)

test("catches a screen error without unmounting siblings and recovers on screen change", function()
	shouldAboutThrow = true

	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = MockPlugin.new(),
	})
	store.navigation.navigateTo("About")

	act(function()
		root:render(React.createElement(FlipbookStoreContext.Provider, {
			store = store,
		}, {
			Sidebar = React.createElement("Frame", {
				Name = "MockSidebar",
			}),
			Screen = React.createElement(Screen),
		}))
	end)

	expect(container:FindFirstChild("MockSidebar")).toBeDefined()
	expect(hasMountedTextMatching("about screen crashed")).toBe(true)

	act(function()
		store.navigation.navigateTo("Settings")
	end)

	expect(container:FindFirstChild("MockSidebar")).toBeDefined()
	expect(hasMountedTextMatching("about screen crashed")).toBe(false)
	expect(container:FindFirstChild("MockSettingsView", true)).toBeDefined()
end)

test("recovers from a failing story screen when selecting another story", function()
	shouldStoryViewThrow = true

	local firstStory = Instance.new("ModuleScript")
	firstStory.Name = "Broken.story"
	firstStory.Parent = container

	local secondStory = Instance.new("ModuleScript")
	secondStory.Name = "Healthy.story"
	secondStory.Parent = container

	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = MockPlugin.new(),
	})
	store.story.openStory(firstStory)

	act(function()
		root:render(React.createElement(FlipbookStoreContext.Provider, {
			store = store,
		}, {
			Sidebar = React.createElement("Frame", {
				Name = "MockSidebar",
			}),
			Screen = React.createElement(Screen),
		}))
	end)

	expect(container:FindFirstChild("MockSidebar")).toBeDefined()
	expect(hasMountedTextMatching("story view crashed")).toBe(true)

	shouldStoryViewThrow = false
	act(function()
		store.story.openStory(secondStory)
	end)

	expect(container:FindFirstChild("MockSidebar")).toBeDefined()
	expect(hasMountedTextMatching("story view crashed")).toBe(false)
	expect(container:FindFirstChild("MockStoryView", true)).toBeDefined()
end)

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

type OpenedScript = {
	script: LuaSourceContainer,
	lineNumber: number?,
}

local openedScripts: { OpenedScript } = {}

-- Required in beforeEach, after Foundation and PluginStore are mocked.
local Screen: typeof(require("./Screen"))

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	openedScripts = {}

	local fakePlugin = MockPlugin.new()
	fakePlugin.OpenScript = function(_self, scriptToOpen: LuaSourceContainer, lineNumber: number?)
		table.insert(openedScripts, {
			script = scriptToOpen,
			lineNumber = lineNumber,
		})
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
	local openButton = findButton("Open at Line 1")
	assert(openButton, 'no "Open at Line 1" button')

	act(function()
		openButton.onActivated()
	end)

	expect(openedScripts).toEqual({
		{
			script = storybookModule,
			lineNumber = 1,
		},
	})
end)

test("hides the script button for unavailable storybooks in embedded mode", function()
	renderUnavailableStorybook(AppMode.EmbeddedClient)

	expect(hasMountedText("Failed to load Broken")).toBe(true)
	expect(findButton("Open at Line 1")).toBeNil()
end)

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createUITestHost = require("@root/Testing/createUITestHost")

type AppMode = FlipbookRuntime.AppMode
type UITestHost = createUITestHost.UITestHost

local AppMode = FlipbookRuntime.AppMode

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local openedScripts: { Instance } = {}

-- Required in beforeEach, after PluginStore is mocked.
local Screen: typeof(require("./Screen"))

local host: UITestHost
local fakePlugin: typeof(MockPlugin.new())
local moduleFolder: Folder

beforeEach(function()
	openedScripts = {}

	fakePlugin = MockPlugin.new()
	fakePlugin.OpenScript = function(_self, scriptToOpen: LuaSourceContainer)
		table.insert(openedScripts, scriptToOpen)
	end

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

	host = createUITestHost()
	moduleFolder = Instance.new("Folder")
	moduleFolder.Parent = host.container
end)

afterEach(function()
	host.destroy()
end)

local function renderUnavailableStorybook(mode: AppMode): ModuleScript
	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = "Broken.storybook"
	storybookModule.Source = 'return { name = "Broken" }'
	storybookModule.Parent = moduleFolder

	local store = createFlipbookStore({
		mode = mode,
		plugin = fakePlugin,
	})
	store.story.showUnavailableStorybook({
		problem = 'missing required field "storyRoots"',
		storybook = {
			name = "Broken",
			storyRoots = {},
			source = storybookModule,
		},
	})

	host.render(React.createElement(ContextProviders, {
		plugin = fakePlugin,
		overlayGui = host.screenGui,
		mode = mode,
		store = store,
	}, {
		Screen = React.createElement(Screen),
	}))

	return storybookModule
end

test("shows a working script button for unavailable storybooks in plugin mode", function()
	local storybookModule = renderUnavailableStorybook(AppMode.PluginWidget)

	expect(host.hasText("Failed to load Broken")).toBe(true)
	local openButton = host.findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	host.click(openButton)

	expect(openedScripts).toEqual({ storybookModule })
end)

test("hides the script button for unavailable storybooks in embedded mode", function()
	renderUnavailableStorybook(AppMode.EmbeddedClient)

	expect(host.hasText("Failed to load Broken")).toBe(true)
	expect(host.findButton("Open in Script Editor")).toBeNil()
end)

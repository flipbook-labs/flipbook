local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local createUITestHost = require("@root/Testing/createUITestHost")

type UITestHost = createUITestHost.UITestHost

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

-- Stands in for the plugin, which specs don't have, and records each script
-- it's asked to open.
local fakePlugin = {
	openedScripts = {} :: { Instance },
}

function fakePlugin.OpenScript(self: typeof(fakePlugin), scriptToOpen: Instance)
	table.insert(self.openedScripts, scriptToOpen)
end

-- Required in beforeEach, after PluginStore is mocked.
local StorybookError: typeof(require("./StorybookError"))

local currentPlugin: typeof(fakePlugin)?
local host: UITestHost
local moduleFolder: Folder

beforeEach(function()
	fakePlugin.openedScripts = {}
	currentPlugin = fakePlugin

	jest.mock(script.Parent.Parent.Plugin.PluginStore, function()
		return {
			get = function()
				return {
					getPlugin = function()
						return currentPlugin
					end,
				}
			end,
		}
	end)

	StorybookError = require("./StorybookError")

	host = createUITestHost()
	moduleFolder = Instance.new("Folder")
	moduleFolder.Parent = host.container
end)

afterEach(function()
	host.destroy()
end)

local function createBrokenStorybook(): (ModuleScript, string)
	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = "Broken.storybook"
	storybookModule.Source = table.concat({
		"return {",
		'\tname = "Broken",',
		'\tstoryRoots = "not a table",',
		"}",
	}, "\n")
	storybookModule.Parent = moduleFolder

	local problem = `[string "{storybookModule:GetFullName()}"]:3: storyRoots must be a table`
	return storybookModule, problem
end

local function renderStorybookError(storybookModule: ModuleScript, problem: string, canOpenScript: boolean?)
	act(function()
		host.root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
			overlayGui = host.screenGui,
		}, {
			StorybookError = React.createElement(StorybookError, {
				unavailableStorybook = {
					problem = problem,
					storybook = {
						name = "Broken",
						storyRoots = {},
						source = storybookModule,
					},
				},
				canOpenScript = canOpenScript,
			}),
		}))
	end)
end

test("opens the failed storybook's module in the Script Editor", function()
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem)

	local openButton = host.findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	host.click(openButton)

	expect(fakePlugin.openedScripts).toEqual({ storybookModule })
end)

test("offers no way to open the script when disabled", function()
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem, false)

	expect(host.hasText("Failed to load Broken")).toBe(true)
	expect(host.findButton("Open in Script Editor")).toBeNil()
end)

test("offers no way to open the script without a plugin", function()
	currentPlugin = nil
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem)

	expect(host.hasText("Failed to load Broken")).toBe(true)
	expect(host.findButton("Open in Script Editor")).toBeNil()
end)

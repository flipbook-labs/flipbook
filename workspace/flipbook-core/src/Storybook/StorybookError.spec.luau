local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local createFoundationStub = require("@root/Testing/createFoundationStub")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

type OpenedScript = {
	script: Instance,
	lineNumber: number?,
}

-- Stands in for the plugin, which specs don't have, and records each script
-- it's asked to open.
local fakePlugin = {
	openedScripts = {} :: { OpenedScript },
}

function fakePlugin.OpenScript(self: typeof(fakePlugin), scriptToOpen: Instance, lineNumber: number?)
	table.insert(self.openedScripts, {
		script = scriptToOpen,
		lineNumber = lineNumber,
	})
end

-- Required in beforeEach, after Foundation and PluginStore are mocked.
local StorybookError: typeof(require("./StorybookError"))

local foundation = createFoundationStub()
local currentPlugin: typeof(fakePlugin)?
local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	fakePlugin.openedScripts = {}
	currentPlugin = fakePlugin

	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)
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

local function createBrokenStorybook(): (ModuleScript, string)
	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = "Broken.storybook"
	storybookModule.Source = table.concat({
		"return {",
		'\tname = "Broken",',
		'\tstoryRoots = "not a table",',
		"}",
	}, "\n")
	storybookModule.Parent = container

	local problem = `[string "{storybookModule:GetFullName()}"]:3: storyRoots must be a table`
	return storybookModule, problem
end

local function renderStorybookError(storybookModule: ModuleScript, problem: string, canOpenScript: boolean?)
	act(function()
		root:render(React.createElement(StorybookError, {
			unavailableStorybook = {
				problem = problem,
				storybook = {
					name = "Broken",
					storyRoots = {},
					source = storybookModule,
				},
			},
			canOpenScript = canOpenScript,
		}))
	end)
end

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

test("opens the failed storybook's module at the line the error points to", function()
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem)

	local openButton = findButton("Open at Line 3")
	assert(openButton, 'no "Open at Line 3" button')

	act(function()
		openButton.onActivated()
	end)

	expect(fakePlugin.openedScripts).toEqual({
		{
			script = storybookModule,
			lineNumber = 3,
		},
	})
end)

test("offers no way to open the script when disabled", function()
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem, false)

	expect(hasMountedText("Failed to load Broken")).toBe(true)
	expect(findButton("Open at Line 3")).toBeNil()
end)

test("offers no way to open the script without a plugin", function()
	currentPlugin = nil
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem)

	expect(hasMountedText("Failed to load Broken")).toBe(true)
	expect(findButton("Open at Line 3")).toBeNil()
end)

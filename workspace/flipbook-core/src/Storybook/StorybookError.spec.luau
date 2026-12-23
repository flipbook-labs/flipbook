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

local openedScripts: { LuaSourceContainer } = {}

-- Required in beforeEach, after Foundation and openScriptDocument are mocked.
local StorybookError: typeof(require("./StorybookError"))

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	openedScripts = {}

	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)
	jest.mock(script.Parent.openScriptDocument, function()
		return function(scriptToOpen: LuaSourceContainer)
			table.insert(openedScripts, scriptToOpen)
		end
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

test("opens the failed storybook's module in the Script Editor", function()
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem)

	local openButton = findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	act(function()
		openButton.onActivated()
	end)

	expect(openedScripts).toEqual({ storybookModule })
end)

test("offers no way to open the script when disabled", function()
	local storybookModule, problem = createBrokenStorybook()
	renderStorybookError(storybookModule, problem, false)

	expect(hasMountedText("Failed to load Broken")).toBe(true)
	expect(findButton("Open in Script Editor")).toBeNil()
end)

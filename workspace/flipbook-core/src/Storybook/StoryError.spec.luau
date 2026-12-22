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

local e = React.createElement

-- Required in beforeEach, after Foundation is mocked.
local StoryError: typeof(require("./StoryError"))

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)

	StoryError = require("./StoryError")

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

local function hasMountedText(pattern: string): boolean
	for _, textProps in foundation.getMountedProps("Text") do
		if typeof(textProps.Text) == "string" and textProps.Text:find(pattern, 1, true) then
			return true
		end
	end
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("TextLabel") or descendant:IsA("TextBox") or descendant:IsA("TextButton") then
			if descendant.Text:find(pattern, 1, true) then
				return true
			end
		end
	end
	return false
end

test("shows the failing module, wrapped error, source preview, and opens the script", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "OutOfRange.story"
	storyModule.Source = table.concat({
		"return {",
		"\tcontrols = {",
		"\t\tcount = {",
		'\t\t\ttype = "Number",',
		"\t\t\tdefault = -10,",
		"\t\t\trange = NumberRange.new(0, 100),",
		"\t\t},",
		"\t},",
		"}",
	}, "\n")
	storyModule.Parent = container

	local openCount = 0

	act(function()
		root:render(e(StoryError, {
			storyModule = storyModule,
			errorMessage = 'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
			onOpenScript = function()
				openCount += 1
			end,
		}))
	end)

	expect(hasMountedText("Failed to load OutOfRange.story")).toBe(true)
	expect(hasMountedText(storyModule:GetFullName())).toBe(true)
	expect(hasMountedText('control "count" (Number)')).toBe(true)
	expect(hasMountedText("Story Source")).toBe(true)

	local openButton = foundation.getMountedProps("Button")[1]
	expect(openButton).toBeDefined()
	expect(openButton.text).toBe("Open in Script Editor")

	act(function()
		openButton.onActivated()
	end)

	expect(openCount).toBe(1)
end)

test("strips internal location prefixes from the summary and collapses stack traces by default", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Slider.story"
	storyModule.Source = table.concat({
		"return {",
		"\tcontrols = {",
		"\t\tvolume = createSliderControl(-5, NumberRange.new(0, 10)),",
		"\t},",
		"}",
	}, "\n")
	storyModule.Parent = container

	local errorWithStack = table.concat({
		'[string "PluginDebugService.user_Flipbook.rbxm.Flipbook.Packages.Storyteller.createSliderControl"]:15: Invalid Slider control: default value "-5" must be a number within the range [0, 10]',
		'[string "ReplicatedStorage.Slider.story"]:3',
		"PluginDebugService.user_Flipbook.rbxm.Flipbook.Packages.ModuleLoader:113",
	}, "\n")

	act(function()
		root:render(e(StoryError, {
			storyModule = storyModule,
			errorMessage = errorWithStack,
		}))
	end)

	expect(hasMountedText('Invalid Slider control: default value "-5"')).toBe(true)
	expect(hasMountedText("ModuleLoader:113")).toBe(false)

	local stackToggle = foundation.getMountedProps("Button")[1]
	expect(stackToggle).toBeDefined()
	expect(stackToggle.text).toBe("Stack Trace (2 frames)")

	act(function()
		stackToggle.onActivated()
	end)

	expect(hasMountedText("ModuleLoader:113")).toBe(true)
end)

test("refreshes the source preview when module Source changes with the same error", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "OutOfRange.story"
	storyModule.Source = 'return { name = "BeforeEdit" }'
	storyModule.Parent = container

	local errorMessage = 'Invalid controls schema: control "count" (Number): bad default'

	act(function()
		root:render(e(StoryError, {
			storyModule = storyModule,
			errorMessage = errorMessage,
		}))
	end)

	expect(hasMountedText("BeforeEdit")).toBe(true)

	act(function()
		storyModule.Source = 'return { name = "AfterEdit" }'
	end)

	expect(hasMountedText("AfterEdit")).toBe(true)
end)

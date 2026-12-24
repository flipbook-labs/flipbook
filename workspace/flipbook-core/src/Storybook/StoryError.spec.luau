local CoreGui = game:GetService("CoreGui")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local MockPlugin = require("@root/Testing/MockPlugin")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createFoundationStub = require("@root/Testing/createFoundationStub")

type AppMode = FlipbookRuntime.AppMode
type LoadedStory = Storyteller.LoadedStory<unknown>

local AppMode = FlipbookRuntime.AppMode
local createLoadedStorybook = FlipbookStoryteller.createLoadedStorybook

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local e = React.createElement

-- Required in beforeEach, after Foundation is mocked.
local ContextProviders: typeof(require("@root/Common/ContextProviders"))
local StoryControlsContext: typeof(require("@root/StoryControls/StoryControlsContext"))
local StoryError: typeof(require("./StoryError"))
local StoryPreview: typeof(require("./StoryPreview"))
local StoryView: typeof(require("./StoryView"))

local foundation = createFoundationStub()
local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)

	ContextProviders = require("@root/Common/ContextProviders")
	StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
	StoryError = require("./StoryError")
	StoryPreview = require("./StoryPreview")
	StoryView = require("./StoryView")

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

local function getRow(lineNumber: number): GuiObject
	local row = container:FindFirstChild(`Line_{lineNumber}`, true)
	assert(row and row:IsA("GuiObject"), `no row for line {lineNumber}`)
	return row
end

test("shows the failing module, wrapped error, highlighted source, and opens the script at the failing line", function()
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

	local openedLine: number? = nil
	local openCount = 0

	act(function()
		root:render(e(StoryError, {
			storyModule = storyModule,
			errorMessage = 'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
			onOpenScript = function(lineNumber)
				openCount += 1
				openedLine = lineNumber
			end,
		}))
	end)

	expect(hasMountedText("Failed to load OutOfRange.story")).toBe(true)
	expect(hasMountedText(`{storyModule:GetFullName()} (line 5)`)).toBe(true)
	expect(hasMountedText('control "count" (Number)')).toBe(true)
	expect(hasMountedText("Story Source")).toBe(true)
	expect(hasMountedText("Line 5 highlighted.")).toBe(true)
	expect(getRow(5).BackgroundTransparency).toBeCloseTo(0.86)
	expect(getRow(4).BackgroundTransparency).toBe(1)

	local openButton = foundation.getMountedProps("Button")[1]
	expect(openButton).toBeDefined()
	expect(openButton.text).toBe("Open at Line 5")

	act(function()
		openButton.onActivated()
	end)

	expect(openCount).toBe(1)
	expect(openedLine).toBe(5)
end)

test("lists all highlighted lines when multiple controls fail validation", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Multiple.story"
	storyModule.Source = table.concat({
		"return {",
		"\tcontrols = {",
		"\t\ttint = {",
		'\t\t\ttype = "Color",',
		'\t\t\tdefault = "red",',
		"\t\t},",
		"\t\tcount = {",
		'\t\t\ttype = "Number",',
		"\t\t\trange = { 0, 100 },",
		"\t\t},",
		"\t},",
		"}",
	}, "\n")
	storyModule.Parent = container

	local err = table.concat({
		"Invalid controls schema:",
		'- control "count" (Number): "range" must be NumberRange, got table',
		'- control "tint" (Color): "default" must be Color3, got string',
	}, "\n")

	act(function()
		root:render(e(StoryError, {
			storyModule = storyModule,
			errorMessage = err,
		}))
	end)

	expect(hasMountedText("Lines 5, 9 highlighted.")).toBe(true)
	expect(getRow(5).BackgroundTransparency).toBeCloseTo(0.86)
	expect(getRow(9).BackgroundTransparency).toBeCloseTo(0.86)
	expect(getRow(4).BackgroundTransparency).toBe(1)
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
	expect(hasMountedText("Line 3 highlighted.")).toBe(true)
	expect(hasMountedText("ModuleLoader:113")).toBe(false)

	local stackToggle = foundation.getMountedProps("Button")[1]
	expect(stackToggle).toBeDefined()
	expect(stackToggle.text).toBe("View stack trace")

	act(function()
		stackToggle.onActivated()
	end)

	expect(hasMountedText("ModuleLoader:113")).toBe(true)
end)

test("refreshes the source preview and highlighted line when module Source changes with the same error", function()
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

	local errorMessage =
		'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]'
	local openedLine: number? = nil

	act(function()
		root:render(e(StoryError, {
			storyModule = storyModule,
			errorMessage = errorMessage,
			onOpenScript = function(lineNumber)
				openedLine = lineNumber
			end,
		}))
	end)

	expect(hasMountedText("Line 5 highlighted.")).toBe(true)

	act(function()
		storyModule.Source = "\n\n" .. storyModule.Source
	end)

	expect(hasMountedText("Line 7 highlighted.")).toBe(true)
	expect(getRow(7).BackgroundTransparency).toBeCloseTo(0.86)
	expect(getRow(5).BackgroundTransparency).toBe(1)

	local openButton = foundation.getMountedProps("Button")[1]
	expect(openButton).toBeDefined()
	expect(openButton.text).toBe("Open at Line 7")

	act(function()
		openButton.onActivated()
	end)

	expect(openedLine).toBe(7)
end)

local function findButton(text: string): typeof(foundation.getMountedProps("Button")[1])?
	for _, buttonProps in foundation.getMountedProps("Button") do
		if buttonProps.text == text then
			return buttonProps
		end
	end
	return nil
end

local function waitUntil(predicate: () -> boolean)
	local elapsed = 0
	while not predicate() and elapsed < 3 do
		act(function()
			task.wait(0.1)
		end)
		elapsed += 0.1
	end
end

test("StoryPreview shows a working script button in plugin mode and hides it in embedded mode", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "FailingPreview.story"
	storyModule.Source = "return {}"
	storyModule.Parent = container

	local failingStory: LoadedStory = {
		id = "FailingPreview",
		name = "FailingPreview",
		story = function()
			error("render exploded")
		end,
		source = storyModule,
		storybook = createLoadedStorybook(),
	}

	local function renderForMode(mode: AppMode): () -> number
		local viewCodeCalls = 0
		local plugin = MockPlugin.new()
		local store = createFlipbookStore({
			mode = mode,
			plugin = plugin,
		})
		store.story.viewCode = function()
			viewCodeCalls += 1
		end

		act(function()
			root:render(e(ContextProviders, {
				plugin = plugin,
				mode = mode,
				store = store,
			}, {
				Controls = e(StoryControlsContext.StoryControlsProvider, {}, {
					StoryPreview = e(StoryPreview, {
						story = failingStory,
					}),
				}),
			}))
		end)

		return function()
			return viewCodeCalls
		end
	end

	local getPluginCalls = renderForMode(AppMode.PluginWidget)
	expect(hasMountedText("Failed to load FailingPreview.story")).toBe(true)
	local openButton = findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	act(function()
		openButton.onActivated()
	end)
	expect(getPluginCalls()).toBe(1)

	renderForMode(AppMode.EmbeddedClient)
	expect(hasMountedText("Failed to load FailingPreview.story")).toBe(true)
	expect(findButton("Open in Script Editor")).toBeNil()
end)

test("StoryView shows a working script button in plugin mode and hides it in embedded mode", function()
	local brokenModule = Instance.new("ModuleScript")
	brokenModule.Name = "BrokenView.story"
	brokenModule.Source = "return {"
	brokenModule.Parent = container

	local function renderForMode(mode: AppMode): () -> (number, number?)
		local viewCodeCalls = 0
		local openedLine: number? = nil
		local plugin = MockPlugin.new()
		local store = createFlipbookStore({
			mode = mode,
			plugin = plugin,
		})
		store.story.viewCode = function(lineNumber: number?)
			viewCodeCalls += 1
			openedLine = lineNumber
		end
		store.story.openStory(brokenModule, createLoadedStorybook())

		act(function()
			root:render(e(ContextProviders, {
				plugin = plugin,
				mode = mode,
				store = store,
			}, {
				StoryView = e(StoryView),
			}))
		end)

		waitUntil(function()
			return hasMountedText("Failed to load BrokenView.story")
		end)

		return function()
			return viewCodeCalls, openedLine
		end
	end

	local getPluginCalls = renderForMode(AppMode.PluginWidget)
	expect(hasMountedText("Failed to load BrokenView.story")).toBe(true)
	local openButton = findButton("Open at Line 1")
	assert(openButton, 'no "Open at Line 1" button')

	act(function()
		openButton.onActivated()
	end)
	local calls, lineNumber = getPluginCalls()
	expect(calls).toBe(1)
	expect(lineNumber).toBe(1)

	renderForMode(AppMode.EmbeddedClient)
	expect(hasMountedText("Failed to load BrokenView.story")).toBe(true)
	expect(findButton("Open at Line 1")).toBeNil()
end)

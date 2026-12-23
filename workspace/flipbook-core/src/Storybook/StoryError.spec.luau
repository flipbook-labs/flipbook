local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local AppMode = require("@root/Enums/AppMode")
local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
local StoryError = require("./StoryError")
local StoryPreview = require("./StoryPreview")
local StoryView = require("./StoryView")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createLoadedStorybook = require("@root/Storybook/createLoadedStorybook")
local createUiTestHost = require("@root/Testing/createUiTestHost")

type AppMode = AppMode.AppMode
type LoadedStory = Storyteller.LoadedStory<unknown>
type UiTestHost = createUiTestHost.UiTestHost

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local e = React.createElement

local host: UiTestHost
local moduleFolder: Folder

beforeEach(function()
	host = createUiTestHost()
	moduleFolder = Instance.new("Folder")
	moduleFolder.Parent = host.container
end)

afterEach(function()
	host.destroy()
end)

local function waitUntil(predicate: () -> boolean)
	local elapsed = 0
	while not predicate() and elapsed < 3 do
		act(function()
			task.wait(0.1)
		end)
		elapsed += 0.1
	end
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
	storyModule.Parent = moduleFolder

	local openCount = 0

	act(function()
		host.root:render(e(ContextProviders, {
			plugin = MockPlugin.new(),
			overlayGui = host.screenGui,
		}, {
			StoryError = e(StoryError, {
				storyModule = storyModule,
				errorMessage = 'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
				onOpenScript = function()
					openCount += 1
				end,
			}),
		}))
	end)

	expect(host.hasText("Failed to load OutOfRange.story")).toBe(true)
	expect(host.hasText(storyModule:GetFullName())).toBe(true)
	expect(host.hasText('control "count" (Number)')).toBe(true)
	expect(host.hasText("Story Source")).toBe(true)

	local openButton = host.findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	host.click(openButton)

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
	storyModule.Parent = moduleFolder

	local errorWithStack = table.concat({
		'[string "PluginDebugService.user_Flipbook.rbxm.Flipbook.Packages.Storyteller.createSliderControl"]:15: Invalid Slider control: default value "-5" must be a number within the range [0, 10]',
		'[string "ReplicatedStorage.Slider.story"]:3',
		"PluginDebugService.user_Flipbook.rbxm.Flipbook.Packages.ModuleLoader:113",
	}, "\n")

	act(function()
		host.root:render(e(ContextProviders, {
			plugin = MockPlugin.new(),
			overlayGui = host.screenGui,
		}, {
			StoryError = e(StoryError, {
				storyModule = storyModule,
				errorMessage = errorWithStack,
			}),
		}))
	end)

	expect(host.hasText('Invalid Slider control: default value "-5"')).toBe(true)
	expect(host.hasText("ModuleLoader:113")).toBe(false)

	local stackToggle = host.findButton("View stack trace")
	assert(stackToggle, 'no "View stack trace" button')

	host.click(stackToggle)

	expect(host.hasText("ModuleLoader:113")).toBe(true)
end)

test("refreshes the source preview when module Source changes with the same error", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "OutOfRange.story"
	storyModule.Source = 'return { name = "BeforeEdit" }'
	storyModule.Parent = moduleFolder

	local errorMessage = 'Invalid controls schema: control "count" (Number): bad default'

	act(function()
		host.root:render(e(ContextProviders, {
			plugin = MockPlugin.new(),
			overlayGui = host.screenGui,
		}, {
			StoryError = e(StoryError, {
				storyModule = storyModule,
				errorMessage = errorMessage,
			}),
		}))
	end)

	expect(host.hasText("BeforeEdit")).toBe(true)

	act(function()
		storyModule.Source = 'return { name = "AfterEdit" }'
		task.wait()
	end)

	expect(host.hasText("AfterEdit")).toBe(true)
end)

test("StoryPreview shows a working script button in plugin mode and hides it in embedded mode", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "FailingPreview.story"
	storyModule.Source = "return {}"
	storyModule.Parent = moduleFolder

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
			host.root:render(e(ContextProviders, {
				plugin = plugin,
				overlayGui = host.screenGui,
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
	expect(host.hasText("Failed to load FailingPreview.story")).toBe(true)
	local openButton = host.findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	host.click(openButton)
	expect(getPluginCalls()).toBe(1)

	renderForMode(AppMode.EmbeddedClient)
	expect(host.hasText("Failed to load FailingPreview.story")).toBe(true)
	expect(host.findButton("Open in Script Editor")).toBeNil()
end)

test("StoryView shows a working script button in plugin mode and hides it in embedded mode", function()
	local brokenModule = Instance.new("ModuleScript")
	brokenModule.Name = "BrokenView.story"
	brokenModule.Source = "return {"
	brokenModule.Parent = moduleFolder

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
		store.story.openStory(brokenModule, createLoadedStorybook())

		act(function()
			host.root:render(e(ContextProviders, {
				plugin = plugin,
				overlayGui = host.screenGui,
				mode = mode,
				store = store,
			}, {
				StoryView = e(StoryView),
			}))
		end)

		waitUntil(function()
			return host.hasText("Failed to load BrokenView.story")
		end)

		return function()
			return viewCodeCalls
		end
	end

	local getPluginCalls = renderForMode(AppMode.PluginWidget)
	expect(host.hasText("Failed to load BrokenView.story")).toBe(true)
	local openButton = host.findButton("Open in Script Editor")
	assert(openButton, 'no "Open in Script Editor" button')

	host.click(openButton)
	expect(getPluginCalls()).toBe(1)

	renderForMode(AppMode.EmbeddedClient)
	expect(host.hasText("Failed to load BrokenView.story")).toBe(true)
	expect(host.findButton("Open in Script Editor")).toBeNil()
end)

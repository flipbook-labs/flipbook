local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Charm = require("@pkg/Charm")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local MockPlugin = require("@root/Testing/MockPlugin")
local StorySelectionKind = require("@root/Storybook/StorySelectionKind")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")

type LoadedStorybook = Storyteller.LoadedStorybook
type LocalStorage = {
	lastOpenedStoryId: string?,
	lastOpenedStoryPath: string?,
	lastOpenedStorybookPath: string?,
	pinnedInstancePaths: { string }?,
}
type StoryModuleRecord = Storyteller.StoryModuleRecord
type StoryModuleRecords = Storyteller.StoryModuleRecords
type StoryRequest = Storyteller.StoryRequest
type UnavailableStorybook = Storyteller.UnavailableStorybook

local AppMode = FlipbookRuntime.AppMode
local findStoryModulesForStorybook = Storyteller.findStoryModulesForStorybook
local getInstancePath = FlipbookStorage.getInstancePath

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local DEFAULT_USER_SETTINGS = {
	rememberLastOpenedStory = true,
	colorMode = "dark",
	themeName = "Default",
	sidebarWidth = 240,
	controlsHeight = 200,
}

local getLocalStorage, setLocalStorage = Charm.signal<<LocalStorage>>({})
local getUserSettings, setUserSettings = Charm.signal(DEFAULT_USER_SETTINGS)
local getAvailableStorybooks, setAvailableStorybooks = Charm.signal<<{ LoadedStorybook }>>({})
local getUnavailableStorybooks, setUnavailableStorybooks = Charm.signal<<{ UnavailableStorybook }>>({})
local getOrphanedStoryModules, setOrphanedStoryModules = Charm.signal<<{ ModuleScript }>>({})
local getRecords, setRecords = Charm.signal<<StoryModuleRecords>>({})

local mockLocalStorageStore = {
	getStorage = getLocalStorage,
	setStorage = setLocalStorage,
	waitForLoaded = function() end,
}

local mockUserSettingsStore = {
	getStorage = getUserSettings,
	setStorage = setUserSettings,
	waitForLoaded = function() end,
}

local mockStoryteller = {
	findStoryModulesForStorybook = findStoryModulesForStorybook,
	getLoadedStorybooks = getAvailableStorybooks,
	getOrphanedStoryModules = getOrphanedStoryModules,
	requestStoryModule = function(_request: StoryRequest)
		return function() end
	end,
	getStoryModuleRecord = function(request: StoryRequest): StoryModuleRecord?
		local recordsForStorybook = getRecords()[request.storybook.source]
		return if recordsForStorybook then recordsForStorybook[request.storyModule] else nil
	end,
	useStorybooks = function()
		local available = ReactCharm.useSignalState(getAvailableStorybooks)
		local unavailable = ReactCharm.useSignalState(getUnavailableStorybooks)
		return React.useMemo(function()
			return {
				available = available,
				unavailable = unavailable,
			}
		end, { available, unavailable } :: { unknown })
	end,
	useOrphanedStoryModules = function()
		return ReactCharm.useSignalState(getOrphanedStoryModules)
	end,
	StorytellerProvider = function(props: { children: React.Node? })
		return React.createElement(React.Fragment, nil, props.children)
	end,
}

-- Required in beforeEach, after Storyteller and settings stores are mocked.
local ContextProviders: typeof(require("@root/Common/ContextProviders"))
local StorybookTreeView: typeof(require("./StorybookTreeView"))

local container: Folder
local fixtureFolder: Folder
local root: ReactRoblox.RootType

local function emptyStory()
	return nil
end

local function createModule(name: string, parent: Instance): ModuleScript
	local module = Instance.new("ModuleScript")
	module.Name = name
	module.Parent = parent
	return module
end

local function createStorybook(name: string, storyRoots: { Instance }): LoadedStorybook
	local source = createModule(`{name}.storybook`, fixtureFolder)
	return {
		name = name,
		source = source,
		storyRoots = storyRoots,
	}
end

local function createLoadedRecord(
	storybook: LoadedStorybook,
	storyModule: ModuleScript,
	name: string,
	entries: { { id: string, name: string } }
): StoryModuleRecord
	local stories = {}
	for _, entry in entries do
		table.insert(stories, {
			id = entry.id,
			name = entry.name,
			story = emptyStory,
			source = storyModule,
			storybook = storybook,
		})
	end

	return {
		status = "Loaded",
		name = name,
		stories = stories,
	}
end

local function setRecord(storybookSource: ModuleScript, storyModule: ModuleScript, record: StoryModuleRecord?)
	setRecords(function(previous)
		local nextRecords = table.clone(previous)
		local nextForStorybook = if previous[storybookSource] then table.clone(previous[storybookSource]) else {}
		nextForStorybook[storyModule] = record
		nextRecords[storybookSource] = nextForStorybook
		return nextRecords
	end)
end

local function renderTreeView()
	local plugin = MockPlugin.new()
	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = plugin,
	})

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = plugin,
			store = store,
		}, {
			StorybookTreeView = React.createElement(StorybookTreeView),
		}))
	end)

	return store
end

beforeEach(function()
	setLocalStorage({})
	setUserSettings(DEFAULT_USER_SETTINGS)
	setAvailableStorybooks({})
	setUnavailableStorybooks({})
	setOrphanedStoryModules({})
	setRecords({})

	jest.mock(script.Parent.Parent.Parent.Parent.Packages.Storyteller, function()
		return mockStoryteller
	end)
	jest.mock(script.Parent.Parent.Plugin.LocalStorageStore, function()
		return {
			get = function()
				return mockLocalStorageStore
			end,
		}
	end)
	jest.mock(script.Parent.Parent.UserSettings.UserSettingsStore, function()
		return {
			get = function()
				return mockUserSettingsStore
			end,
		}
	end)

	ContextProviders = require("@root/Common/ContextProviders")
	StorybookTreeView = require("./StorybookTreeView")

	container = Instance.new("Folder")
	container.Parent = CoreGui
	root = ReactRoblox.createRoot(container)

	fixtureFolder = Instance.new("Folder")
	fixtureFolder.Name = `StorybookTreeViewSpec_{HttpService:GenerateGUID(false)}`
	fixtureFolder.Parent = ReplicatedStorage
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
	fixtureFolder:Destroy()
	jest.resetAllMocks()
end)

test("waits for the module record and restores a saved secondary Story ID", function()
	local storyRoot = Instance.new("Folder")
	storyRoot.Name = "Stories"
	storyRoot.Parent = fixtureFolder
	local buttonStory = createModule("Button.story", storyRoot)
	local storybook = createStorybook("Components", { storyRoot })

	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(buttonStory),
		lastOpenedStorybookPath = getInstancePath(storybook.source),
		lastOpenedStoryId = "secondary",
	})
	setAvailableStorybooks({ storybook })

	local store = renderTreeView()
	expect(store.story.getSelectedStory()).toBeUndefined()

	act(function()
		setRecord(
			storybook.source,
			buttonStory,
			createLoadedRecord(storybook, buttonStory, "Buttons", {
				{ id = "primary", name = "Primary" },
				{ id = "secondary", name = "Secondary" },
			})
		)
	end)

	expect(store.story.getSelectedStory()).toEqual({
		kind = StorySelectionKind.Story,
		storyModule = buttonStory,
		storybook = storybook,
		storyId = "secondary",
	})
	expect(getLocalStorage()).toEqual({
		lastOpenedStoryPath = getInstancePath(buttonStory),
		lastOpenedStorybookPath = getInstancePath(storybook.source),
		lastOpenedStoryId = "secondary",
	})
end)

test("restores the saved Storybook when two Storybooks include the same Story module", function()
	local storyRoot = Instance.new("Folder")
	storyRoot.Name = "Stories"
	storyRoot.Parent = fixtureFolder
	local sharedStory = createModule("Shared.story", storyRoot)
	local firstStorybook = createStorybook("First", { storyRoot })
	local secondStorybook = createStorybook("Second", { storyRoot })

	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(sharedStory),
		lastOpenedStorybookPath = getInstancePath(secondStorybook.source),
		lastOpenedStoryId = "secondary",
	})
	setAvailableStorybooks({ firstStorybook, secondStorybook })
	setRecord(
		firstStorybook.source,
		sharedStory,
		createLoadedRecord(firstStorybook, sharedStory, "Shared", {
			{ id = "primary", name = "Primary" },
			{ id = "secondary", name = "Secondary" },
		})
	)
	setRecord(
		secondStorybook.source,
		sharedStory,
		createLoadedRecord(secondStorybook, sharedStory, "Shared", {
			{ id = "primary", name = "Primary" },
			{ id = "secondary", name = "Secondary" },
		})
	)

	local store = renderTreeView()

	expect(store.story.getSelectedStory()).toEqual({
		kind = StorySelectionKind.Story,
		storyModule = sharedStory,
		storybook = secondStorybook,
		storyId = "secondary",
	})
end)

test("restores older settings that only saved lastOpenedStoryPath", function()
	local storyRoot = Instance.new("Folder")
	storyRoot.Name = "Stories"
	storyRoot.Parent = fixtureFolder
	local buttonStory = createModule("Button.story", storyRoot)
	local storybook = createStorybook("Components", { storyRoot })

	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(buttonStory),
	})
	setAvailableStorybooks({ storybook })
	setRecord(
		storybook.source,
		buttonStory,
		createLoadedRecord(storybook, buttonStory, "Buttons", {
			{ id = "primary", name = "Primary" },
			{ id = "secondary", name = "Secondary" },
		})
	)

	local store = renderTreeView()

	expect(store.story.getSelectedStory()).toEqual({
		kind = StorySelectionKind.Story,
		storyModule = buttonStory,
		storybook = storybook,
		storyId = "primary",
	})
	expect(getLocalStorage()).toEqual({
		lastOpenedStoryPath = getInstancePath(buttonStory),
		lastOpenedStorybookPath = getInstancePath(storybook.source),
		lastOpenedStoryId = "primary",
	})
end)

test("does not restore a nested child Story module whose ID matches the parent's saved ID", function()
	local storyRoot = Instance.new("Folder")
	storyRoot.Name = "Stories"
	storyRoot.Parent = fixtureFolder
	local parentStory = createModule("Parent.story", storyRoot)
	local nestedStory = createModule("Alpha.story", parentStory)
	local storybook = createStorybook("Components", { storyRoot })

	-- The parent no longer exports "default", while its nested child module does.
	-- Restoration must stay on the parent module and fall back to its first Story.
	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(parentStory),
		lastOpenedStorybookPath = getInstancePath(storybook.source),
		lastOpenedStoryId = "default",
	})
	setAvailableStorybooks({ storybook })
	setRecord(
		storybook.source,
		parentStory,
		createLoadedRecord(storybook, parentStory, "Parents", {
			{ id = "primary", name = "Primary" },
			{ id = "secondary", name = "Secondary" },
		})
	)
	setRecord(
		storybook.source,
		nestedStory,
		createLoadedRecord(storybook, nestedStory, "Alpha", {
			{ id = "default", name = "Alpha" },
		})
	)

	local store = renderTreeView()

	expect(store.story.getSelectedStory()).toEqual({
		kind = StorySelectionKind.Story,
		storyModule = parentStory,
		storybook = storybook,
		storyId = "primary",
	})
end)

test("restores the parent's matching Story when both parent and nested child export the saved ID", function()
	local storyRoot = Instance.new("Folder")
	storyRoot.Name = "Stories"
	storyRoot.Parent = fixtureFolder
	local parentStory = createModule("Parent.story", storyRoot)
	local nestedStory = createModule("Alpha.story", parentStory)
	local storybook = createStorybook("Components", { storyRoot })

	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(parentStory),
		lastOpenedStorybookPath = getInstancePath(storybook.source),
		lastOpenedStoryId = "default",
	})
	setAvailableStorybooks({ storybook })
	setRecord(
		storybook.source,
		parentStory,
		createLoadedRecord(storybook, parentStory, "Parents", {
			{ id = "primary", name = "Primary" },
			{ id = "default", name = "Default" },
		})
	)
	setRecord(
		storybook.source,
		nestedStory,
		createLoadedRecord(storybook, nestedStory, "Alpha", {
			{ id = "default", name = "Alpha" },
		})
	)

	local store = renderTreeView()

	expect(store.story.getSelectedStory()).toEqual({
		kind = StorySelectionKind.Story,
		storyModule = parentStory,
		storybook = storybook,
		storyId = "default",
	})
end)

test("restores an Unavailable Story module into its error view even when a Story ID was saved", function()
	local storyRoot = Instance.new("Folder")
	storyRoot.Name = "Stories"
	storyRoot.Parent = fixtureFolder
	local brokenStory = createModule("Broken.story", storyRoot)
	local storybook = createStorybook("Components", { storyRoot })

	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(brokenStory),
		lastOpenedStorybookPath = getInstancePath(storybook.source),
		lastOpenedStoryId = "default",
	})
	setAvailableStorybooks({ storybook })

	local store = renderTreeView()
	expect(store.story.getSelectedStory()).toBeUndefined()

	act(function()
		setRecord(storybook.source, brokenStory, {
			status = "Unavailable",
			problem = "syntax error",
		})
	end)

	expect(store.story.getSelectedStory()).toEqual({
		kind = StorySelectionKind.Story,
		storyModule = brokenStory,
		storybook = storybook,
	})
end)

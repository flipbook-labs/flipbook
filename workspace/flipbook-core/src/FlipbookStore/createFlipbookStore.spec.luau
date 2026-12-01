local Charm = require("@pkg/Charm")
local JestGlobals = require("@pkg/JestGlobals")

local AppMode = require("@root/Enums/AppMode")
local MockPlugin = require("@root/Testing/MockPlugin")
local StorySelectionKind = require("@root/Storybook/StorySelectionKind")
local createFlipbookStore = require("./createFlipbookStore")
local createLoadedStorybook = require("@root/Storybook/createLoadedStorybook")
local navigationEnums = require("@root/Navigation/enums")

local expect = JestGlobals.expect
local test = JestGlobals.test

local function createStore()
	return createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = MockPlugin.new(),
	})
end

test("creates independent app state", function()
	local firstStore = createStore()
	local secondStore = createStore()

	firstStore.navigation.navigateTo(navigationEnums.Screen.Settings)
	firstStore.story.openStory(Instance.new("ModuleScript"), nil)

	expect(firstStore.navigation.getCurrentScreen()).toBe(navigationEnums.Screen.Settings)
	expect(firstStore.story.getSelectionKind()).toBe(StorySelectionKind.Story)
	expect(secondStore.navigation.getCurrentScreen()).toBe(navigationEnums.Screen.Home)
	expect(secondStore.story.getSelectionKind()).toBe(StorySelectionKind.None)
end)

test("opens stories through one app command", function()
	local store = createStore()
	local storyModule = Instance.new("ModuleScript")
	store.navigation.navigateTo(navigationEnums.Screen.Settings)

	store.openStory(storyModule, nil)

	local selectedStory = store.story.getSelectedStory()
	assert(selectedStory ~= nil, "the app command should select the story")
	expect(selectedStory.storyModule).toBe(storyModule)
	expect(store.navigation.getCurrentScreen()).toBe(navigationEnums.Screen.Home)
end)

test("notifies only subscribers affected by a state change", function()
	local store = createStore()
	store.story.openStory(Instance.new("ModuleScript"), nil)

	local selectionUpdates = 0
	local zoomUpdates = 0
	local stopSelection = Charm.subscribe(store.story.getSelectedStory, function()
		selectionUpdates += 1
	end)
	local stopZoom = Charm.subscribe(store.story.getZoom, function()
		zoomUpdates += 1
	end)

	store.story.zoomIn()
	store.navigation.navigateTo(navigationEnums.Screen.Settings)
	stopSelection()
	stopZoom()

	expect(selectionUpdates).toBe(0)
	expect(zoomUpdates).toBe(1)
end)

test("keeps the launch data it was created with", function()
	local launchData = {
		search = "Button",
		story = "ReplicatedStorage/Button.story",
	}
	local store = createFlipbookStore({
		mode = AppMode.EmbeddedClient,
		plugin = MockPlugin.new(),
		launchData = launchData,
	})

	expect(store.getLaunchData()).toBe(launchData)
	expect(createStore().getLaunchData()).toBeUndefined()
end)

test("asks to rebuild every Storybook and reloads the open story when all Storybooks are refreshed", function()
	local store = createStore()
	store.openStory(Instance.new("ModuleScript"), nil)

	store.refreshStorybooks()

	local refresh = store.getStorybookRefresh()
	assert(refresh ~= nil, "refreshing should request a rebuild")
	expect(refresh.storybookModule).toBeUndefined()
	expect(store.story.getRefreshCount()).toBe(1)
end)

test("reloads the open story when its own Storybook is refreshed", function()
	local store = createStore()
	local storybook = createLoadedStorybook()
	store.openStory(Instance.new("ModuleScript"), storybook)

	store.refreshStorybook(storybook.source)

	local refresh = store.getStorybookRefresh()
	assert(refresh ~= nil, "refreshing should request a rebuild")
	expect(refresh.storybookModule).toBe(storybook.source)
	expect(store.story.getRefreshCount()).toBe(1)
end)

test("leaves the open story alone when a different Storybook is refreshed", function()
	local store = createStore()
	local otherStorybookModule = Instance.new("ModuleScript")
	store.openStory(Instance.new("ModuleScript"), createLoadedStorybook())

	store.refreshStorybook(otherStorybookModule)

	local refresh = store.getStorybookRefresh()
	assert(refresh ~= nil, "refreshing should request a rebuild")
	expect(refresh.storybookModule).toBe(otherStorybookModule)
	expect(store.story.getRefreshCount()).toBe(0)
end)

test("makes a new request each time the same Storybook is refreshed", function()
	local store = createStore()
	local storybookModule = Instance.new("ModuleScript")
	local requests = 0
	local stop = Charm.subscribe(store.getStorybookRefresh, function()
		requests += 1
	end)

	store.refreshStorybook(storybookModule)
	store.refreshStorybook(storybookModule)
	stop()

	expect(requests).toBe(2)
end)

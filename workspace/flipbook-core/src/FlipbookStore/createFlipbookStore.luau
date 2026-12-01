local Charm = require("@pkg/Charm")
local Storyteller = require("@pkg/Storyteller")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local AppMode = require("@root/Enums/AppMode")
local CommonTypes = require("@root/Common/types")
local EmbeddingTypes = require("@root/Embedding/types")
local createNavigationStore = require("@root/Navigation/createNavigationStore")
local createStoryStore = require("@root/Storybook/createStoryStore")
local createTelemetry = require("@root/Telemetry/createTelemetry")
local navigationEnums = require("@root/Navigation/enums")

type AppMode = AppMode.AppMode
type LaunchData = EmbeddingTypes.LaunchData
type LoadedStorybook = Storyteller.LoadedStorybook
type NavigationStore = createNavigationStore.NavigationStore
type Pluginlike = CommonTypes.Pluginlike
type StoryStore = createStoryStore.StoryStore
type TelemetryClient = Telemetry.TelemetryClient
type UnavailableStorybook = Storyteller.UnavailableStorybook

export type Options = {
	mode: AppMode,
	plugin: Pluginlike,
	launchData: LaunchData?,
	telemetry: TelemetryClient?,
}

--[[
	A request to rebuild the sidebar's tree from what Storyteller reports now.
	Each request is a new table, so asking twice for the same Storybook still
	rebuilds it twice.
]]
export type StorybookRefresh = {
	-- The Storybook to rebuild. When nil, the whole tree is rebuilt, including
	-- unavailable Storybooks and Stories that no Storybook covers.
	storybookModule: ModuleScript?,
}

export type FlipbookStore = {
	navigation: NavigationStore,
	story: StoryStore,
	telemetry: TelemetryClient,
	getLaunchData: () -> LaunchData?,
	openStory: (storyModule: ModuleScript?, storybook: LoadedStorybook?) -> (),
	showUnavailableStorybook: (unavailableStorybook: UnavailableStorybook) -> (),
	getStorybookRefresh: () -> StorybookRefresh?,
	refreshStorybooks: () -> (),
	refreshStorybook: (storybookModule: ModuleScript) -> (),
}

local function createFlipbookStore(options: Options): FlipbookStore
	local telemetry = options.telemetry or createTelemetry(options.mode, options.plugin)
	local navigation = createNavigationStore(telemetry)
	local story = createStoryStore({
		mode = options.mode,
		plugin = options.plugin,
		telemetry = telemetry,
	})

	local getStorybookRefresh, setStorybookRefresh = Charm.signal<<StorybookRefresh?>>(nil)

	local function getLaunchData(): LaunchData?
		return options.launchData
	end

	local function openStory(storyModule: ModuleScript?, storybook: LoadedStorybook?)
		navigation.navigateTo(navigationEnums.Screen.Home)
		story.openStory(storyModule, storybook)
	end

	local function refreshStorybooks()
		setStorybookRefresh({})
		story.refreshStory()
	end

	local function refreshStorybook(storybookModule: ModuleScript)
		setStorybookRefresh({
			storybookModule = storybookModule,
		})

		local selectedStory = story.getSelectedStory()
		if selectedStory and selectedStory.storybook.source == storybookModule then
			story.refreshStory()
		end
	end

	return {
		navigation = navigation,
		story = story,
		telemetry = telemetry,
		getLaunchData = getLaunchData,
		openStory = openStory,
		showUnavailableStorybook = story.showUnavailableStorybook,
		getStorybookRefresh = getStorybookRefresh,
		refreshStorybooks = refreshStorybooks,
		refreshStorybook = refreshStorybook,
	}
end

return createFlipbookStore

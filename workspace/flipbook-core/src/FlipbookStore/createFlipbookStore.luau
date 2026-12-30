local FlipbookHttp = require("@workspace/flipbook-http/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Storyteller = require("@pkg/Storyteller")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local QuickstartTypes = require("@root/Quickstart/types")
local createNavigationStore = require("@root/Navigation/createNavigationStore")
local createStoryStore = require("@root/Storybook/createStoryStore")
local logCallbacks = require("@root/Common/logCallbacks")
local navigationEnums = require("@root/Navigation/enums")

type AppMode = FlipbookRuntime.AppMode
type LaunchData = FlipbookRuntime.LaunchData
type LoadedStorybook = Storyteller.LoadedStorybook
type NavigationStore = createNavigationStore.NavigationStore
type Pluginlike = FlipbookRuntime.Pluginlike
type StoryStore = createStoryStore.StoryStore
type TelemetryClient = Telemetry.TelemetryClient
type UnavailableStorybook = Storyteller.UnavailableStorybook
type VirtualStoryDefinition = QuickstartTypes.VirtualStoryDefinition

export type Options = {
	mode: AppMode,
	plugin: Pluginlike,
	launchData: LaunchData?,
	telemetry: TelemetryClient?,
}

export type FlipbookStore = {
	navigation: NavigationStore,
	story: StoryStore,
	telemetry: TelemetryClient,
	getLaunchData: () -> LaunchData?,
	openStory: (storyModule: ModuleScript?, storybook: LoadedStorybook?) -> (),
	openVirtualStory: (story: VirtualStoryDefinition) -> (),
	showUnavailableStorybook: (unavailableStorybook: UnavailableStorybook) -> (),
}

local function createFlipbookStore(options: Options): FlipbookStore
	local telemetry = options.telemetry
		or FlipbookHttp.createTelemetry(options.mode, options.plugin, {
			log = logCallbacks,
		})
	local navigation = createNavigationStore(telemetry)
	local story = createStoryStore({
		mode = options.mode,
		plugin = options.plugin,
		telemetry = telemetry,
	})

	local function getLaunchData(): LaunchData?
		return options.launchData
	end

	local function openStory(storyModule: ModuleScript?, storybook: LoadedStorybook?)
		navigation.navigateTo(navigationEnums.Screen.Home)
		story.openStory(storyModule, storybook)
	end

	local function openVirtualStory(virtualStory: VirtualStoryDefinition)
		navigation.navigateTo(navigationEnums.Screen.Home)
		story.openVirtualStory(virtualStory)
	end

	return {
		navigation = navigation,
		story = story,
		telemetry = telemetry,
		getLaunchData = getLaunchData,
		openStory = openStory,
		openVirtualStory = openVirtualStory,
		showUnavailableStorybook = story.showUnavailableStorybook,
	}
end

return createFlipbookStore

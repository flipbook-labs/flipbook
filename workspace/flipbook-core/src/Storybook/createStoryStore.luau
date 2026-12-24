local Selection = game:GetService("Selection")

local Charm = require("@pkg/Charm")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local Storyteller = require("@pkg/Storyteller")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local StorySelectionKind = require("@root/Storybook/StorySelectionKind")
local types = require("@root/Storybook/types")

local createLoadedStorybook = FlipbookStoryteller.createLoadedStorybook

type AppMode = FlipbookRuntime.AppMode
type LoadedStorybook = Storyteller.LoadedStorybook
type Pluginlike = FlipbookRuntime.Pluginlike
type SelectedStory = types.SelectedStory
type StoryControlsStore = FlipbookStoryteller.StoryControlsStore
type StorySelection = types.StorySelection
type StorySelectionKind = StorySelectionKind.StorySelectionKind
type TelemetryClient = Telemetry.TelemetryClient
type UnavailableStorybook = Storyteller.UnavailableStorybook

local ZOOM_INCREMENT = 0.25

export type Options = {
	mode: AppMode,
	plugin: Pluginlike,
	telemetry: TelemetryClient?,
}

export type StoryStore = {
	getSelectionKind: () -> StorySelectionKind,
	getSelectedStory: () -> SelectedStory?,
	getUnavailableStorybook: () -> UnavailableStorybook?,
	openStory: (storyModule: ModuleScript?, storybook: LoadedStorybook?) -> (),
	showUnavailableStorybook: (unavailableStorybook: UnavailableStorybook) -> (),

	getActiveControlsStore: () -> StoryControlsStore?,
	setActiveControlsStore: (store: StoryControlsStore?) -> (),

	getAreStoryActionsDisabled: () -> boolean,
	getIsInspecting: () -> boolean,
	getIsMountedInViewport: () -> boolean,
	getMode: () -> AppMode,
	getStoryContainer: () -> GuiBase2d?,
	getZoom: () -> number,
	setIsInspecting: (isInspecting: boolean) -> (),
	setStoryContainer: (storyContainer: GuiBase2d?) -> (),
	toggleInspect: () -> (),
	viewportPreview: () -> (),
	viewCode: () -> (),
	viewExplorer: () -> (),
	zoomIn: () -> (),
	zoomOut: () -> (),
}

local function createStoryStore(options: Options): StoryStore
	local defaultStorybook = createLoadedStorybook()
	local getSelection, setSelection = Charm.signal<<StorySelection>>({
		kind = StorySelectionKind.None,
	})
	local getActiveControlsStore, setActiveControlsStore = Charm.signal<<StoryControlsStore?>>(nil)
	local getIsInspecting, setIsInspectingSignal = Charm.signal(false)
	local getIsMountedInViewport, setIsMountedInViewport = Charm.signal(false)
	local getStoryContainer, setStoryContainer = Charm.signal<<GuiBase2d?>>(nil)
	local getZoom, setZoom = Charm.signal(0)

	local getSelectionKind = Charm.computed<<StorySelectionKind>>(function()
		return getSelection().kind
	end)

	local getSelectedStory = Charm.computed(function(): SelectedStory?
		local selection = getSelection()
		return if selection.kind == StorySelectionKind.Story then selection else nil
	end)

	local getUnavailableStorybook = Charm.computed(function(): UnavailableStorybook?
		local selection = getSelection()
		return if selection.kind == StorySelectionKind.UnavailableStorybook then selection.unavailableStorybook else nil
	end)

	local getAreStoryActionsDisabled = Charm.computed(function()
		return getSelectedStory() == nil
	end)

	local function getMode(): AppMode
		return options.mode
	end

	local function reportStoryOpened()
		if options.telemetry then
			options.telemetry.capture({
				eventName = "StoryOpened",
			})
		end
	end

	local function openStory(storyModule: ModuleScript?, storybook: LoadedStorybook?)
		Charm.batch(function()
			setActiveControlsStore(nil)
			setZoom(0)

			if storyModule == nil then
				setIsInspectingSignal(false)
				setSelection({
					kind = StorySelectionKind.None,
				})
				return
			end

			setSelection({
				kind = StorySelectionKind.Story,
				storyModule = storyModule,
				storybook = storybook or defaultStorybook,
			})
		end)
		reportStoryOpened()
	end

	local function showUnavailableStorybook(unavailableStorybook: UnavailableStorybook)
		Charm.batch(function()
			setActiveControlsStore(nil)
			setIsInspectingSignal(false)
			setZoom(0)
			setSelection({
				kind = StorySelectionKind.UnavailableStorybook,
				unavailableStorybook = unavailableStorybook,
			})
		end)
	end

	local function setIsInspecting(isInspecting: boolean)
		if isInspecting and getSelectedStory() == nil then
			return
		end

		setIsInspectingSignal(isInspecting)
	end

	local function toggleInspect()
		if getSelectedStory() == nil then
			return
		end

		setIsInspectingSignal(function(isInspecting)
			return not isInspecting
		end)
	end

	local function viewportPreview()
		setIsMountedInViewport(function(isMounted)
			return not isMounted
		end)
	end

	local function viewCode()
		local selectedStory = getSelectedStory()
		if selectedStory == nil then
			return
		end

		Selection:Set({ selectedStory.storyModule })
		options.plugin:OpenScript(selectedStory.storyModule)
	end

	local function viewExplorer()
		local storyContainer = getStoryContainer()
		if storyContainer == nil then
			return
		end

		Selection:Set({ storyContainer:FindFirstAncestorWhichIsA("GuiObject") or storyContainer })
	end

	local function zoomIn()
		setZoom(function(currentZoom)
			return currentZoom + ZOOM_INCREMENT
		end)
	end

	local function zoomOut()
		setZoom(function(currentZoom)
			return currentZoom - ZOOM_INCREMENT
		end)
	end

	return {
		getSelectionKind = getSelectionKind,
		getSelectedStory = getSelectedStory,
		getUnavailableStorybook = getUnavailableStorybook,
		openStory = openStory,
		showUnavailableStorybook = showUnavailableStorybook,

		getActiveControlsStore = getActiveControlsStore,
		setActiveControlsStore = setActiveControlsStore,

		getAreStoryActionsDisabled = getAreStoryActionsDisabled,
		getIsInspecting = getIsInspecting,
		getIsMountedInViewport = getIsMountedInViewport,
		getMode = getMode,
		getStoryContainer = getStoryContainer,
		getZoom = getZoom,
		setIsInspecting = setIsInspecting,
		setStoryContainer = setStoryContainer,
		toggleInspect = toggleInspect,
		viewportPreview = viewportPreview,
		viewCode = viewCode,
		viewExplorer = viewExplorer,
		zoomIn = zoomIn,
		zoomOut = zoomOut,
	}
end

return createStoryStore

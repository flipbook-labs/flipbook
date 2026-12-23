local Selection = game:GetService("Selection")

local Charm = require("@pkg/Charm")
local Storyteller = require("@pkg/Storyteller")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local AppMode = require("@root/Enums/AppMode")
local StorySelectionKind = require("@root/Storybook/StorySelectionKind")
local createLoadedStorybook = require("@root/Storybook/createLoadedStorybook")
local createStoryControlsStore = require("@root/StoryControls/createStoryControlsStore")
local logger = require("@root/logger")
local tryGetService = require("@root/Permissions/tryGetService")
local types = require("@root/Storybook/types")

type AppMode = AppMode.AppMode
type LoadedStorybook = Storyteller.LoadedStorybook
type SelectedStory = types.SelectedStory
type StoryControlsStore = createStoryControlsStore.StoryControlsStore
type StorySelection = types.StorySelection
type StorySelectionKind = StorySelectionKind.StorySelectionKind
type TelemetryClient = Telemetry.TelemetryClient
type UnavailableStorybook = Storyteller.UnavailableStorybook

local ZOOM_INCREMENT = 0.25

export type Options = {
	mode: AppMode,
	telemetry: TelemetryClient?,
	openScriptDocument: ((storyModule: ModuleScript) -> (boolean, string?))?,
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
	getIsMountedInViewport: () -> boolean,
	getMode: () -> AppMode,
	getStoryContainer: () -> GuiBase2d?,
	getZoom: () -> number,
	setStoryContainer: (storyContainer: GuiBase2d?) -> (),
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
			setZoom(0)
			setSelection({
				kind = StorySelectionKind.UnavailableStorybook,
				unavailableStorybook = unavailableStorybook,
			})
		end)
	end

	local function viewportPreview()
		setIsMountedInViewport(function(isMounted)
			return not isMounted
		end)
	end

	local function openScriptDocument(storyModule: ModuleScript)
		if options.openScriptDocument then
			local didOpen, problem = options.openScriptDocument(storyModule)
			if not didOpen then
				logger:Warn(`Failed to open {storyModule:GetFullName()}: {problem}`)
			end
			return
		end

		local scriptEditorService = tryGetService("ScriptEditorService")
		if scriptEditorService and scriptEditorService:IsA("ScriptEditorService") then
			task.spawn(function()
				local ok, didOpen, problem =
					pcall(scriptEditorService.OpenScriptDocumentAsync, scriptEditorService, storyModule)
				if not ok then
					logger:Warn(`Failed to open {storyModule:GetFullName()}: {didOpen}`)
				elseif not didOpen then
					logger:Warn(`Failed to open {storyModule:GetFullName()}: {problem}`)
				end
			end)
		end
	end

	local function viewCode()
		local selectedStory = getSelectedStory()
		if selectedStory == nil then
			return
		end

		pcall(Selection.Set, Selection, { selectedStory.storyModule })
		openScriptDocument(selectedStory.storyModule)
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
		getIsMountedInViewport = getIsMountedInViewport,
		getMode = getMode,
		getStoryContainer = getStoryContainer,
		getZoom = getZoom,
		setStoryContainer = setStoryContainer,
		viewportPreview = viewportPreview,
		viewCode = viewCode,
		viewExplorer = viewExplorer,
		zoomIn = zoomIn,
		zoomOut = zoomOut,
	}
end

return createStoryStore

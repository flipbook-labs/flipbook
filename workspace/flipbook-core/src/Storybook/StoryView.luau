local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PluginStore = require("@root/Plugin/PluginStore")
local StoryCanvas = require("@root/Storybook/StoryCanvas")
local StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
local StoryError = require("@root/Storybook/StoryError")
local StoryPreview = require("@root/Storybook/StoryPreview")
local types = require("@root/Storybook/types")
local useAgentStoryRegistration = require("@root/Agent/useAgentStoryRegistration")
local useExtraStoryProps = require("@root/Storybook/useExtraStoryProps")

local View = Foundation.View

local AppMode = FlipbookRuntime.AppMode
local createStoryControlsStore = FlipbookStoryteller.createStoryControlsStore

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState
local useStory = Storyteller.useStory
local useOverlay = Foundation.Hooks.useOverlay

type SelectedStory = types.SelectedStory
type StoryJourneys = FlipbookJourneys.StoryJourneys

type SelectedStoryViewProps = {
	selectedStory: SelectedStory,
}

local function SelectedStoryView(props: SelectedStoryViewProps)
	local flipbookStore = FlipbookStoreContext.use()
	local story, storyError = useStory(props.selectedStory.storyModule, props.selectedStory.storybook)
	--[[
		When an edit to a Story module fails to load, Storyteller keeps the
		module's record `Loaded` with the last version that loaded, and puts the
		error in the record's `problem`. `useStory` returns that last version
		without the error, so the record is read here to show the error above
		the preview.

		A module that has never loaded has an `Unavailable` record instead, and
		`useStory` already returns its problem as `storyError`. Only `Loaded`
		records are read here, so the error isn't shown twice.

		`getStoryModuleRecord` reads Storyteller's shared runtime, while
		`useStory` reads the store from the nearest `StorytellerProvider`. They
		agree because `ContextProviders` mounts that provider without a custom
		store.
	]]
	local storyProblem = useSignalState(function()
		local record = Storyteller.getStoryModuleRecord({
			storyModule = props.selectedStory.storyModule,
			storybook = props.selectedStory.storybook,
		})
		return if record and record.status == "Loaded" then record.problem else nil
	end, { props.selectedStory.storyModule, props.selectedStory.storybook } :: { unknown })
	local pluginStore = useSignalState(PluginStore.get)
	local plugin = useSignalState(pluginStore.getPlugin)
	local overlayGui = useOverlay()
	local controlsStore = useMemo(function()
		return createStoryControlsStore(if story then story.controls else nil)
	end, { story } :: { unknown })
	useAgentStoryRegistration(props.selectedStory.storyModule, story, controlsStore)

	useEffect(function()
		flipbookStore.story.setActiveControlsStore(controlsStore)

		return function()
			if flipbookStore.story.getActiveControlsStore() == controlsStore then
				flipbookStore.story.setActiveControlsStore(nil)
			end
		end
	end, { controlsStore, flipbookStore } :: { unknown })

	local extraProps = useExtraStoryProps({
		plugin = plugin,
		widget = overlayGui,
	})
	local onOpenScript = if flipbookStore.story.getMode() == AppMode.PluginWidget
		then flipbookStore.story.viewCode
		else nil

	local previewResetVersion, setPreviewResetVersion = useState(0)
	local onResetStory = useCallback(function()
		controlsStore.resetControls()
		setPreviewResetVersion(function(prev)
			return prev + 1
		end)
	end, { controlsStore })

	local storyJourneys: StoryJourneys? = useMemo(function(): StoryJourneys?
		if story == nil or story.journeys == nil or next(story.journeys) == nil then
			return nil
		end
		return story.journeys :: StoryJourneys
	end, { story } :: { unknown })

	return e(
		StoryControlsContext.StoryControlsProvider,
		{
			store = controlsStore,
		},
		e(View, {
			tag = "size-full bg-surface-200",
		}, {
			Error = storyError ~= nil and e(StoryError, {
				errorMessage = storyError,
				storyModule = props.selectedStory.storyModule,
				onOpenScript = onOpenScript,
			}),

			Story = story ~= nil and e(StoryCanvas, {
				title = story.name,
				summary = story.summary,
				problem = storyProblem,
				controlsSchema = story.controls,
				journeys = storyJourneys,
				storyKey = story,
				onResetStory = onResetStory,
			}, {
				StoryPreview = React.createElement(StoryPreview, {
					story = story,
					extraProps = extraProps,
					resetVersion = previewResetVersion,
				}),
			}),
		})
	)
end

local function StoryView(): React.Node
	local flipbookStore = FlipbookStoreContext.use()
	local selectedStory = useSignalState(flipbookStore.story.getSelectedStory)

	if selectedStory == nil then
		return nil
	end

	return e(SelectedStoryView, {
		selectedStory = selectedStory,
	})
end

return React.memo(StoryView)

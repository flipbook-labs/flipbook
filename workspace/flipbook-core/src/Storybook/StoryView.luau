local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PluginStore = require("@root/Plugin/PluginStore")
local StoryBottomPanel = require("@root/Storybook/StoryBottomPanel")
local StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
local StoryError = require("@root/Storybook/StoryError")
local StoryPreview = require("@root/Storybook/StoryPreview")
local StoryProblemNotice = require("@root/Storybook/StoryProblemNotice")
local types = require("@root/Storybook/types")
local useAgentStoryRegistration = require("@root/Agent/useAgentStoryRegistration")
local useExtraStoryProps = require("@root/Storybook/useExtraStoryProps")

local Divider = Foundation.Divider
local Text = Foundation.Text
local View = Foundation.View

local AppMode = FlipbookRuntime.AppMode
local createStoryControlsStore = FlipbookStoryteller.createStoryControlsStore

local e = React.createElement
local getStoryModuleRecord = Storyteller.getStoryModuleRecord
local requestStoryModule = Storyteller.requestStoryModule
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState
local useOverlay = Foundation.Hooks.useOverlay

type SelectedStory = types.SelectedStory
type StoryJourneys = FlipbookJourneys.StoryJourneys

type SelectedStoryViewProps = {
	selectedStory: SelectedStory,
}

local function SelectedStoryView(props: SelectedStoryViewProps)
	local flipbookStore = FlipbookStoreContext.use()

	useEffect(function()
		return requestStoryModule({
			storyModule = props.selectedStory.storyModule,
			storybook = props.selectedStory.storybook,
			priority = "Interactive",
		})
	end, { props.selectedStory.storyModule, props.selectedStory.storybook } :: { unknown })

	local storyRecord = useSignalState(function()
		return getStoryModuleRecord({
			storyModule = props.selectedStory.storyModule,
			storybook = props.selectedStory.storybook,
		})
	end, { props.selectedStory.storyModule, props.selectedStory.storybook } :: { unknown })

	--[[
		When a Story module fails to load with no prior working version,
		Storyteller marks the record "Unavailable" and puts the error in
		`problem`, which becomes `storyError`. When an edit to a loaded module
		fails to load, Storyteller keeps the record "Loaded" with the last
		working version and puts the error in `problem`, which becomes
		`storyProblem`.
	]]
	local story = if storyRecord and storyRecord.status == "Loaded" then storyRecord.stories[1] else nil
	local storyError = if storyRecord and storyRecord.status == "Unavailable" then storyRecord.problem else nil
	local storyProblem = if storyRecord and storyRecord.status == "Loaded" then storyRecord.problem else nil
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

	local hasControls = story ~= nil and story.controls ~= nil and next(story.controls) ~= nil
	local hasBottomPanel = hasControls or storyJourneys ~= nil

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

			Story = story ~= nil and e(View, {
				tag = "col size-full",
			}, {
				Info = e(View, {
					LayoutOrder = 1,
					tag = "auto-y col gap-small padding-large size-full-0",
				}, {
					Title = e(Text, {
						LayoutOrder = 1,
						Text = story.name,
						tag = {
							-- NOTE (Paul): Super nitpick-y, but keeping all this on
							-- one line made for some really weird formatting that I
							-- couldn't accept.
							["auto-y content-emphasis size-full-0"] = true,
							["text-align-x-left text-align-y-top text-heading-large text-wrap"] = true,
						},
					}),

					Summary = story.summary ~= nil and e(Text, {
						LayoutOrder = 2,
						Text = story.summary,
						sizeConstraint = { MaxSize = Vector2.new(600, math.huge) },
						tag = "auto-y size-full-0 text-align-x-left text-align-y-top text-body-medium text-wrap",
					}),
				}),

				Divider = e(Divider, {
					LayoutOrder = 2,
				}),

				Preview = e(View, {
					LayoutOrder = 3,
					tag = "shrink size-full",
				}, {
					StoryPreview = React.createElement(StoryPreview, {
						story = story,
						extraProps = extraProps,
						resetVersion = previewResetVersion,
					}),

					-- Drawn over the bottom of the preview rather than above it,
					-- so the Story doesn't move each time the notice appears or
					-- clears while someone types.
					Problem = storyProblem ~= nil and e(StoryProblemNotice, {
						problem = storyProblem,
					}),
				}),

				BottomPanel = hasBottomPanel and e(StoryBottomPanel, {
					LayoutOrder = 4,
					controlsSchema = story.controls,
					journeys = storyJourneys,
					storyKey = story,
					onResetStory = onResetStory,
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

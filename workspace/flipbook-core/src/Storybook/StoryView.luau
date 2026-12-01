local Charm = require("@pkg/Charm")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PluginStore = require("@root/Plugin/PluginStore")
local StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
local StoryControlsPanel = require("@root/StoryControls/StoryControlsPanel")
local StoryError = require("@root/Storybook/StoryError")
local StoryPreview = require("@root/Storybook/StoryPreview")
local StoryProblemNotice = require("@root/Storybook/StoryProblemNotice")
local createStoryControlsStore = require("@root/StoryControls/createStoryControlsStore")
local types = require("@root/Storybook/types")
local useAgentStoryRegistration = require("@root/Agent/useAgentStoryRegistration")
local useExtraStoryProps = require("@root/Storybook/useExtraStoryProps")

local Divider = Foundation.Divider
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useStory = Storyteller.useStory
local useOverlay = Foundation.Hooks.useOverlay

type SelectedStory = types.SelectedStory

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
	--[[
		A refresh asks Storyteller for the open Story again with a copy of its
		Storybook. Storyteller counts a different Storybook table with the same
		source as a new version of that Storybook, so it loads the Story again
		with a new ModuleLoader. The Story and everything it requires run from
		scratch, which recovers a Story whose cause of failure was fixed
		somewhere Storyteller doesn't watch for edits.

		The request is released right away. `useStory` holds its own request
		for the same record, which keeps the record and the reload alive. Both
		reach the same store for the reason given above.
	]]
	useEffect(
		function()
			return Charm.subscribe(flipbookStore.story.getRefreshCount, function()
				local release = Storyteller.requestStoryModule({
					storyModule = props.selectedStory.storyModule,
					storybook = table.clone(props.selectedStory.storybook),
					priority = "Interactive",
				})
				release()
			end)
		end,
		{
			flipbookStore,
			props.selectedStory.storyModule,
			props.selectedStory.storybook,
		} :: { unknown }
	)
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
					}),

					-- Drawn over the bottom of the preview rather than above it,
					-- so the Story doesn't move each time the notice appears or
					-- clears while someone types.
					Problem = storyProblem ~= nil and e(StoryProblemNotice, {
						problem = storyProblem,
					}),
				}),

				Controls = story.controls ~= nil and next(story.controls) ~= nil and e(StoryControlsPanel, {
					LayoutOrder = 4,
					controlsSchema = story.controls,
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

local CoreGui = game:GetService("CoreGui")

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local AppMode = require("@root/Enums/AppMode")
local ErrorBoundary = require("@root/Common/ErrorBoundary")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local StoryError = require("@root/Storybook/StoryError")
local types = require("@root/Storybook/types")
local useNativeGuiProps = require("@root/Common/useNativeGuiProps")
local useStoryControlValues = require("@root/StoryControls/useStoryControlValues")

local e = React.createElement
local useCallback = React.useCallback
local useState = React.useState
local useSignalState = ReactCharm.useSignalState

type LoadedStory = Storyteller.LoadedStory<unknown>

export type Props = {
	story: LoadedStory,

	extraProps: types.ExtraStoryProps?,
	LayoutOrder: number?,
}

local function StoryPreview(props: Props): React.Node
	local flipbookStore = FlipbookStoreContext.use()
	local isMountedInViewport = useSignalState(flipbookStore.story.getIsMountedInViewport)
	local zoom = useSignalState(flipbookStore.story.getZoom)
	local controls = useStoryControlValues()
	local errState, setErrState = useState<<{ story: LoadedStory, message: string }?>>(nil)
	local err = if errState and errState.story == props.story then errState.message else nil
	local onError = useCallback(function(message: string)
		setErrState({
			story = props.story,
			message = message,
		})
	end, { props.story } :: { unknown })
	local onOpenScript = if flipbookStore.story.getMode() == AppMode.PluginWidget
		then flipbookStore.story.viewCode
		else nil
	local storyPreviewRef = useNativeGuiProps({
		InputSink = Enum.InputSink.All,
	}, flipbookStore.story.setStoryContainer)

	if err then
		return e(StoryError, {
			LayoutOrder = props.LayoutOrder,
			errorMessage = err,
			storyModule = props.story.source,
			onOpenScript = onOpenScript,
		})
	end

	--[[
		Storyteller reports most Story errors through `onError`, but an error
		that escapes the Story would otherwise unmount all of Flipbook. The
		boundary shows it like any other Story error, and clears once a
		different Story is selected.
	]]
	local storyContainer = e(ErrorBoundary, {
		resetKey = props.story,
		fallback = function(problem: string)
			return e(StoryError, {
				errorMessage = problem,
				storyModule = props.story.source,
				onOpenScript = onOpenScript,
			})
		end,
	}, {
		StoryContainer = e(Storyteller.StoryContainer, {
			story = props.story,
			controls = controls,
			extraProps = props.extraProps,
			onError = onError,
		}),
	})

	if isMountedInViewport then
		return ReactRoblox.createPortal({
			Story = e("ScreenGui", {
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				ref = flipbookStore.story.setStoryContainer,
			}, {
				StoryContainer = storyContainer,
			}),
		}, CoreGui)
	end

	return e(Foundation.ScrollView, {
		InputSink = Enum.InputSink.All,
		tag = "size-full",
		scroll = {
			ScrollingDirection = Enum.ScrollingDirection.XY,
			AutomaticCanvasSize = Enum.AutomaticSize.XY,
			CanvasSize = UDim2.fromScale(0, 0),
		},
		layout = {
			FillDirection = Enum.FillDirection.Vertical,
		},
		LayoutOrder = props.LayoutOrder,
		ref = storyPreviewRef,
	}, {
		Scale = e("UIScale", {
			Scale = 1 + zoom,
		}),

		StoryContainer = storyContainer,
	})
end

--[[
	Memoized so the preview renders again only when its own props change. The
	Story view around it renders again for other reasons, such as the problem
	notice appearing or clearing while someone edits a Story that fails to
	load.

	That matters because Storyteller's StoryContainer updates the Story the
	first time it renders again after mounting, even when nothing changed.
	Most renderers update in place. The manual renderer, used for Stories
	that are a function or an Instance, updates by tearing the Story down and
	running it again, so the Story would lose whatever state it had.
]]
return React.memo(StoryPreview)

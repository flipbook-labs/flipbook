local CoreGui = game:GetService("CoreGui")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local ErrorBoundary = require("@root/Common/ErrorBoundary")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local StoryError = require("@root/Storybook/StoryError")
local types = require("@root/Storybook/types")
local useStoryControlValues = require("@root/StoryControls/useStoryControlValues")

local AppMode = FlipbookRuntime.AppMode
local e = React.createElement
local useCallback = React.useCallback
local useState = React.useState
local useSignalState = ReactCharm.useSignalState

type LoadedStory = Storyteller.LoadedStory<unknown>

export type Props = {
	story: LoadedStory,

	extraProps: types.ExtraStoryProps?,
	resetVersion: number?,
	LayoutOrder: number?,
}

local function StoryPreview(props: Props): React.Node
	local flipbookStore = FlipbookStoreContext.use()
	local isMountedInViewport = useSignalState(flipbookStore.story.getIsMountedInViewport)
	local zoom = useSignalState(flipbookStore.story.getZoom)
	local controls = useStoryControlValues()
	local errState, setErrState = useState<<{ story: LoadedStory, resetVersion: number?, message: string }?>>(nil)
	local err = if errState
			and errState.story == props.story
			and errState.resetVersion == props.resetVersion
		then errState.message
		else nil
	local onError = useCallback(function(message: string)
		setErrState({
			story = props.story,
			resetVersion = props.resetVersion,
			message = message,
		})
	end, { props.story, props.resetVersion } :: { unknown })
	local onOpenScript = if flipbookStore.story.getMode() == AppMode.PluginWidget
		then flipbookStore.story.viewCode
		else nil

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
	local storyInstanceKey = `StoryContainer_{props.resetVersion or 0}`

	local storyChildren: { [string]: React.Node } = {
		[storyInstanceKey] = e(Storyteller.StoryContainer, {
			story = props.story,
			controls = controls,
			extraProps = props.extraProps,
			onError = onError,
		}),
	}

	local storyContainer = e(ErrorBoundary, {
		resetKeys = { props.story, props.resetVersion or 0 } :: { unknown },
		fallback = function(problem: string)
			return e(StoryError, {
				errorMessage = problem,
				storyModule = props.story.source,
				onOpenScript = onOpenScript,
			})
		end,
	}, storyChildren)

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
		ref = flipbookStore.story.setStoryContainer,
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

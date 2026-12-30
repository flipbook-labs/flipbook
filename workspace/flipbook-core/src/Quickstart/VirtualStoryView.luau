local CoreGui = game:GetService("CoreGui")

local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local QuickstartTypes = require("@root/Quickstart/types")
local StoryCanvas = require("@root/Storybook/StoryCanvas")
local StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
local useColorMode = require("@root/Common/useColorMode")
local useStoryControlValues = require("@root/StoryControls/useStoryControlValues")
local useThemeName = require("@root/Common/useThemeName")

local createStoryControlsStore = FlipbookStoryteller.createStoryControlsStore

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

type VirtualStoryDefinition = QuickstartTypes.VirtualStoryDefinition

type VirtualStoryPreviewProps = {
	story: VirtualStoryDefinition,
	resetVersion: number,
}

local function VirtualStoryPreview(props: VirtualStoryPreviewProps): React.Node
	local flipbookStore = FlipbookStoreContext.use()
	local isMountedInViewport = useSignalState(flipbookStore.story.getIsMountedInViewport)
	local zoom = useSignalState(flipbookStore.story.getZoom)
	local controls = useStoryControlValues()
	local colorMode: useColorMode.ColorMode = useColorMode()
	local themeName: Foundation.ThemeName = useThemeName()

	local contentKey = `VirtualStory_{props.story.id}_{props.resetVersion}`
	local contentChildren: { [string]: React.Node } = {
		[contentKey] = props.story.render({
			controls = (controls or {}) :: { [string]: unknown },
			colorMode = colorMode,
			themeName = themeName,
		}),
	}

	if isMountedInViewport then
		return ReactRoblox.createPortal({
			Story = e("ScreenGui", {
				ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
				ref = flipbookStore.story.setStoryContainer,
			}, contentChildren),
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
		ref = flipbookStore.story.setStoryContainer,
	}, {
		Scale = e("UIScale", {
			Scale = 1 + zoom,
		}),

		Content = e(Foundation.View, {
			tag = "size-full-0 auto-y",
		}, contentChildren),
	})
end

type SelectedVirtualStoryViewProps = {
	story: VirtualStoryDefinition,
}

local function SelectedVirtualStoryView(props: SelectedVirtualStoryViewProps): React.Node
	local flipbookStore = FlipbookStoreContext.use()
	local controlsStore = useMemo(function()
		return createStoryControlsStore(props.story.controls)
	end, { props.story } :: { unknown })

	useEffect(function()
		flipbookStore.story.setActiveControlsStore(controlsStore)

		return function()
			if flipbookStore.story.getActiveControlsStore() == controlsStore then
				flipbookStore.story.setActiveControlsStore(nil)
			end
		end
	end, { controlsStore, flipbookStore } :: { unknown })

	local previewResetVersion, setPreviewResetVersion = useState(0)
	local onResetStory = useCallback(function()
		controlsStore.resetControls()
		setPreviewResetVersion(function(prev)
			return prev + 1
		end)
	end, { controlsStore })

	return e(
		StoryControlsContext.StoryControlsProvider,
		{
			store = controlsStore,
		},
		e(Foundation.View, {
			tag = "size-full bg-surface-200",
		}, {
			Canvas = e(StoryCanvas, {
				title = props.story.name,
				summary = props.story.summary,
				controlsSchema = props.story.controls,
				journeys = props.story.journeys,
				storyKey = props.story,
				onResetStory = onResetStory,
			}, {
				Preview = e(VirtualStoryPreview, {
					story = props.story,
					resetVersion = previewResetVersion,
				}),
			}),
		})
	)
end

local function VirtualStoryView(): React.Node
	local flipbookStore = FlipbookStoreContext.use()
	local selectedVirtualStory = useSignalState(flipbookStore.story.getSelectedVirtualStory)

	if selectedVirtualStory == nil then
		return nil
	end

	return e(SelectedVirtualStoryView, {
		story = selectedVirtualStory.story,
	})
end

return React.memo(VirtualStoryView)

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local Constants = require("@root/constants")
local PanelTypes = require("@root/Panels/types")
local ResizablePanel = require("@root/Panels/ResizablePanel")
local StoryControls = require("@root/StoryControls/StoryControls")
local StoryJourneysPanel = require("@root/StoryJourneys/StoryJourneysPanel")
local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")

local View = Foundation.View

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

type StoryJourneys = FlipbookJourneys.StoryJourneys

export type StoryBottomPanelProps = {
	LayoutOrder: number?,
	controlsSchema: Storyteller.StoryControlsSchema?,
	journeys: StoryJourneys?,
	storyKey: unknown,
	onResetStory: () -> (),
}

local function countEntries(dictionary: { [string]: unknown }?): number
	if dictionary == nil then
		return 0
	end
	local count = 0
	for _ in dictionary do
		count += 1
	end
	return count
end

local function StoryBottomPanel(props: StoryBottomPanelProps): React.Node
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)

	local hasControls = countEntries(props.controlsSchema :: { [string]: unknown }?) > 0
	local journeyCount = countEntries(props.journeys :: { [string]: unknown }?)
	local hasJourneys = journeyCount > 0

	local defaultTab = if hasControls then "controls" else "journeys"
	local activeTabId, setActiveTabId = useState(defaultTab)

	useEffect(function()
		if activeTabId == "controls" and not hasControls and hasJourneys then
			setActiveTabId("journeys")
		elseif activeTabId == "journeys" and not hasJourneys and hasControls then
			setActiveTabId("controls")
		end
	end, { activeTabId, hasControls, hasJourneys } :: { unknown })

	local tabs = useMemo(function(): { Foundation.TabItem }
		local items: { Foundation.TabItem } = {}
		if hasControls then
			table.insert(items, {
				id = "controls",
				text = "Controls",
				isDisabled = not hasJourneys,
			})
		end
		if hasJourneys then
			table.insert(items, {
				id = "journeys",
				text = `Journeys ({journeyCount})`,
				isDisabled = not hasControls,
			})
		end
		return items
	end, { hasControls, hasJourneys, journeyCount } :: { unknown })

	local onTabActivated = useCallback(function(id: number | string)
		setActiveTabId(tostring(id))
	end, {})

	local onResizeEnd = useCallback(function(newSize: Vector2)
		userSettingsStore.setStorage(function(prev)
			local nextStorage = table.clone(prev)
			nextStorage.controlsHeight = newSize.Y
			return nextStorage
		end)
	end, { userSettingsStore })

	if not hasControls and not hasJourneys then
		return nil
	end

	return e(ResizablePanel, {
		LayoutOrder = props.LayoutOrder,
		dragHandles = { PanelTypes.DragHandle.Top },
		initialSize = UDim2.new(1, 0, 0, userSettings.controlsHeight),
		minSize = Vector2.new(0, Constants.CONTROLS_MIN_HEIGHT),
		maxSize = Vector2.new(math.huge, Constants.CONTROLS_MAX_HEIGHT),
		minRemainingSize = Vector2.new(0, Constants.CONTROLS_MIN_REMAINING_HEIGHT),
		onResizeEnd = onResizeEnd,
	}, {
		Container = e(View, {
			tag = "bg-surface-100 col size-full",
		}, {
			TabsWrapper = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y padding-x-medium gap-y-small",
			}, {
				Tabs = e(Foundation.Tabs, {
					tabs = tabs,
					activeTabId = activeTabId,
					onActivated = onTabActivated,
					fillBehavior = Foundation.Enums.FillBehavior.Fit,
					LayoutOrder = 1,
				}),
			}),

			Body = e(View, {
				LayoutOrder = 2,
				tag = "col shrink size-full",
			}, {
				Controls = activeTabId == "controls" and props.controlsSchema ~= nil and e(StoryControls, {
					controlsSchema = props.controlsSchema,
					hideTabs = true,
				}),

				Journeys = activeTabId == "journeys" and props.journeys ~= nil and e(StoryJourneysPanel, {
					journeys = props.journeys,
					storyKey = props.storyKey,
					onResetStory = props.onResetStory,
				}),
			}),
		}),
	})
end

return React.memo(StoryBottomPanel)

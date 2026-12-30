local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local Constants = require("@root/constants")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PanelTypes = require("@root/Panels/types")
local ResizablePanel = require("@root/Panels/ResizablePanel")
local StoryControls = require("@root/StoryControls/StoryControls")
local StoryJourneysPanel = require("@root/StoryJourneys/StoryJourneysPanel")
local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")

local IconButton = Foundation.IconButton
local IconName = Foundation.Enums.IconName
local InputSize = Foundation.Enums.InputSize
local PopoverAlign = Foundation.Enums.PopoverAlign
local PopoverSide = Foundation.Enums.PopoverSide
local Tooltip = Foundation.Tooltip
local View = Foundation.View

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

local COLLAPSED_HEADER_HEIGHT = 48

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
	local flipbookStore = FlipbookStoreContext.use()
	local requestedTab = useSignalState(flipbookStore.story.getRequestedBottomPanelTab)
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)

	local hasControls = countEntries(props.controlsSchema :: { [string]: unknown }?) > 0
	local journeyCount = countEntries(props.journeys :: { [string]: unknown }?)
	local hasJourneys = journeyCount > 0

	local defaultTab = if hasControls then "controls" else "journeys"
	local activeTabId, setActiveTabId = useState(defaultTab)
	local isCollapsed, setIsCollapsed = useState(false)

	useEffect(
		function()
			if requestedTab == "controls" and hasControls then
				setActiveTabId("controls")
				setIsCollapsed(false)
				flipbookStore.story.requestBottomPanelTab(nil)
			elseif requestedTab == "journeys" and hasJourneys then
				setActiveTabId("journeys")
				setIsCollapsed(false)
				flipbookStore.story.requestBottomPanelTab(nil)
			end
		end,
		{
			requestedTab,
			hasControls,
			hasJourneys,
			flipbookStore,
		} :: { unknown }
	)

	useEffect(function()
		if activeTabId == "controls" and not hasControls and hasJourneys then
			setActiveTabId("journeys")
		elseif activeTabId == "journeys" and not hasJourneys and hasControls then
			setActiveTabId("controls")
		end
	end, { activeTabId, hasControls, hasJourneys } :: { unknown })

	local tabs = useMemo(
		function(): { Foundation.TabItem }
			local items: { Foundation.TabItem } = {}
			if hasControls then
				table.insert(items, {
					id = "controls",
					text = "Controls",
					-- Keep single tabs clickable while collapsed so clicking the tab reopens the drawer.
					isDisabled = not hasJourneys and not isCollapsed,
				})
			end
			if hasJourneys then
				table.insert(items, {
					id = "journeys",
					text = `Journeys ({journeyCount})`,
					isDisabled = not hasControls and not isCollapsed,
				})
			end
			return items
		end,
		{
			hasControls,
			hasJourneys,
			journeyCount,
			isCollapsed,
		} :: { unknown }
	)

	local onTabActivated = useCallback(function(id: number | string)
		setActiveTabId(tostring(id))
		setIsCollapsed(false)
	end, {})

	local onToggleCollapse = useCallback(function()
		setIsCollapsed(function(prev)
			return not prev
		end)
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
		collapsible = true,
		isCollapsed = isCollapsed,
		collapsedSize = Vector2.new(0, COLLAPSED_HEADER_HEIGHT),
		onCollapsedChange = setIsCollapsed,
		onResizeEnd = onResizeEnd,
	}, {
		Container = e(View, {
			tag = "bg-surface-100 col size-full",
		}, {
			TabsWrapper = e(View, {
				LayoutOrder = 1,
				tag = "auto-y padding-x-medium size-full-0",
			}, {
				Tabs = e(Foundation.Tabs, {
					tabs = tabs,
					activeTabId = activeTabId,
					onActivated = onTabActivated,
					fillBehavior = Foundation.Enums.FillBehavior.Fit,
				}),

				CollapseToggle = e(View, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.fromScale(1, 0.5),
					ZIndex = 5,
					tag = "auto-xy",
				}, {
					Tooltip = e(Tooltip, {
						align = PopoverAlign.End,
						side = PopoverSide.Top,
						title = if isCollapsed then "Expand Panel" else "Collapse Panel",
					}, {
						Trigger = e(IconButton, {
							icon = if isCollapsed then IconName.ChevronSmallUp else IconName.ChevronSmallDown,
							onActivated = onToggleCollapse,
							size = InputSize.XSmall,
						}),
					}),
				}),
			}),

			Body = e(View, {
				LayoutOrder = 2,
				Visible = not isCollapsed,
				tag = "col shrink size-full",
			}, {
				ControlsTab = props.controlsSchema ~= nil and e(View, {
					Visible = activeTabId == "controls",
					tag = "col size-full",
				}, {
					Controls = e(StoryControls, {
						controlsSchema = props.controlsSchema,
						hideTabs = true,
					}),
				}),

				JourneysTab = props.journeys ~= nil and e(View, {
					Visible = activeTabId == "journeys",
					tag = "col size-full",
				}, {
					Journeys = e(StoryJourneysPanel, {
						controlsSchema = props.controlsSchema,
						journeys = props.journeys,
						storyKey = props.storyKey,
						onResetStory = props.onResetStory,
					}),
				}),
			}),
		}),
	})
end

return React.memo(StoryBottomPanel)

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")

local Constants = require("@root/constants")
local PanelTypes = require("@root/Panels/types")
local ResizablePanel = require("@root/Panels/ResizablePanel")
local StoryControls = require("@root/StoryControls/StoryControls")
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
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

local COLLAPSED_HEADER_HEIGHT = 48

export type StoryControlsPanelProps = StoryControls.StoryControlsProps & Foundation.CommonProps

local function StoryControlsPanel(props: StoryControlsPanelProps)
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)
	local isCollapsed, setIsCollapsed = useState(false)

	local onToggleCollapse = useCallback(function()
		setIsCollapsed(function(prev)
			return not prev
		end)
	end, {})

	local onTabActivated = useCallback(function(_id: number | string)
		setIsCollapsed(false)
	end, {})

	local onResizeEnd = useCallback(function(newSize: Vector2)
		userSettingsStore.setStorage(function(prev)
			local nextStorage = table.clone(prev)
			nextStorage.controlsHeight = newSize.Y
			return nextStorage
		end)
	end, { userSettingsStore })

	return e(ResizablePanel, {
		LayoutOrder = if typeof(props.LayoutOrder) == "number" then props.LayoutOrder else nil,
		dragHandles = { PanelTypes.DragHandle.Top },
		initialSize = UDim2.new(1, 0, 0, userSettings.controlsHeight),
		maxSize = Vector2.new(math.huge, Constants.CONTROLS_MAX_HEIGHT),
		minSize = Vector2.new(0, Constants.CONTROLS_MIN_HEIGHT),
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
					tabs = {
						{
							id = "controls",
							text = "Controls",
							isDisabled = not isCollapsed,
						},
					},
					activeTabId = "controls",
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

			Body = not isCollapsed and e(View, {
				LayoutOrder = 2,
				tag = "col shrink size-full",
			}, {
				StoryControls = e(StoryControls, {
					controlsSchema = props.controlsSchema,
					hideTabs = true,
				}),
			}),
		}),
	})
end

return React.memo(StoryControlsPanel)

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local StorybookTreeView = require("@root/Storybook/StorybookTreeView")

local IconButton = Foundation.IconButton
local IconName = Foundation.Enums.IconName
local InputSize = Foundation.Enums.InputSize
local PopoverAlign = Foundation.Enums.PopoverAlign
local PopoverSide = Foundation.Enums.PopoverSide
local ScrollView = Foundation.ScrollView
local SearchInput = Foundation.SearchInput
local Tooltip = Foundation.Tooltip
local View = Foundation.View
local withCommonProps = Foundation.Utility.withCommonProps

local e = React.createElement
local useCallback = React.useCallback
local useState = React.useState

type SidebarProps = {
	topbarInset: Rect?,
} & Foundation.CommonProps

local function Sidebar(props: SidebarProps)
	local flipbookStore = FlipbookStoreContext.use()
	local launchData = flipbookStore.getLaunchData()
	local initialSearchTerm = if launchData then launchData.search else nil
	local searchTerm: string?, setSearchTerm = useState(initialSearchTerm)
	local onSearchTermChanged = useCallback(function(newSearchTerm: string)
		setSearchTerm(if newSearchTerm == "" then nil else newSearchTerm)
	end, {})

	return e(
		View,
		withCommonProps(props, {
			tag = "bg-surface-0 col size-full",
			padding = if props.topbarInset
				then {
					top = UDim.new(0, math.max(props.topbarInset.Max.Y, 0)),
				}
				else nil,
		}),
		{
			Search = e(View, {
				LayoutOrder = 1,
				tag = "align-y-center auto-y gap-small padding-medium row size-full-0",
			}, {
				SearchBar = e(View, {
					LayoutOrder = 1,
					tag = "auto-y shrink size-full-0",
				}, {
					SearchInput = e(SearchInput, {
						onChanged = onSearchTermChanged,
						placeholder = "Search...",
						size = InputSize.Small,
						text = searchTerm or "",
						width = UDim.new(1, 0),
					}),
				}),

				Refresh = e(Tooltip, {
					LayoutOrder = 2,
					align = PopoverAlign.Center,
					side = PopoverSide.Bottom,
					title = "Refresh Storybooks",
				}, {
					Trigger = e(IconButton, {
						icon = IconName.TwoArrowsSpinClockwise,
						onActivated = flipbookStore.refreshStorybooks,
						size = InputSize.Small,
					}),
				}),
			}),

			Content = e(ScrollView, {
				LayoutOrder = 2,
				scroll = {
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					CanvasSize = UDim2.fromScale(0, 0),
					ScrollingDirection = Enum.ScrollingDirection.Y,
				},
				layout = {
					FillDirection = Enum.FillDirection.Vertical,
				},
				tag = "shrink size-full",
			}, {
				StorybookTreeView = e(StorybookTreeView, {
					searchTerm = searchTerm,
				}),
			}),
		}
	)
end

return React.memo(Sidebar)

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PanelTypes = require("@root/Panels/types")
local ResizablePanel = require("@root/Panels/ResizablePanel")
local Screen = require("@root/Navigation/Screen")
local Sidebar = require("@root/Panels/Sidebar")
local TelemetryConsentDialog = require("@root/Telemetry/TelemetryConsentDialog")
local Topbar = require("@root/Panels/Topbar")
local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")
local constants = require("@root/constants")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")
local useAgentRegistration = require("@root/Agent/useAgentRegistration")
local useTopbarInset = require("@root/Embedding/useTopbarInset")

local AppMode = FlipbookRuntime.AppMode
local BuildChannel = FlipbookRuntime.BuildChannel
local BuildTarget = FlipbookRuntime.BuildTarget
local getLoadedStorybooks = Storyteller.getLoadedStorybooks
local getUnavailableStorybooks = Storyteller.getUnavailableStorybooks
local useEffect = React.useEffect
local useSignalState = ReactCharm.useSignalState

local function FlipbookApp()
	local flipbookStore = FlipbookStoreContext.use()
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)
	local loadedStorybooks = useSignalState(getLoadedStorybooks)
	local unavailableStorybooks = useSignalState(getUnavailableStorybooks)

	local buildInfo = FlipbookRuntime.getBuildInfo()
	local appRef = React.useRef<<GuiObject?>>(nil)
	local topbarInset = useTopbarInset(appRef)
	local isSidebarCollapsed, setIsSidebarCollapsed = React.useState(false)
	local onToggleSidebar = React.useCallback(function()
		setIsSidebarCollapsed(function(prev)
			return not prev
		end)
	end, {})

	-- The embedded app extends into the Roblox topbar, so it lays out around
	-- the core buttons drawn on top of it.
	local occludingTopbarInset = if flipbookStore.story.getMode() == AppMode.EmbeddedClient then topbarInset else nil

	--[[
		The navigation store sends a PageChanged event when navigateTo or goBack
		runs. Creating the store sends nothing, so building one has no side
		effects. This sends the event for the screen the app opens on, once the
		app mounts with its store.
	]]
	useEffect(function()
		flipbookStore.navigation.reportCurrentScreen()
	end, { flipbookStore })

	useAgentRegistration({
		getCurrentStory = function()
			local selectedStory = flipbookStore.story.getSelectedStory()
			if selectedStory == nil then
				return nil, nil
			end
			return selectedStory.storyModule, selectedStory.storybook
		end,
		storybooks = {
			available = loadedStorybooks,
			unavailable = unavailableStorybooks,
		},
		openStory = flipbookStore.openStory,
	})

	return React.createElement(Foundation.View, {
		tag = "size-full row align-y-center flex-between",
		ref = appRef,
	}, {
		SidebarWrapper = React.createElement(ResizablePanel, {
			LayoutOrder = nextLayoutOrder(),
			initialSize = UDim2.new(0, userSettings.sidebarWidth, 1, 0),
			dragHandles = { PanelTypes.DragHandle.Right },
			minSize = Vector2.new(constants.SIDEBAR_MIN_WIDTH, 0),
			maxSize = Vector2.new(constants.SIDEBAR_MAX_WIDTH, math.huge),
			minRemainingSize = Vector2.new(constants.SIDEBAR_MIN_REMAINING_WIDTH, 0),
			collapsible = true,
			isCollapsed = isSidebarCollapsed,
			collapsedSize = Vector2.zero,
			onCollapsedChange = setIsSidebarCollapsed,
			onResizeEnd = function(newSize: Vector2)
				userSettingsStore.setStorage(function(prev)
					local nextStorage = table.clone(prev)
					nextStorage.sidebarWidth = newSize.X
					return nextStorage
				end)
			end,
		}, {
			Sidebar = React.createElement(Sidebar, {
				topbarInset = occludingTopbarInset,
			}),
		}),

		MainWrapper = React.createElement(Foundation.View, {
			tag = "size-full col shrink bg-surface-100",
			LayoutOrder = nextLayoutOrder(),
		}, {
			Topbar = React.createElement(Topbar, {
				showDevBadge = buildInfo.channel == BuildChannel.Development,
				showBetaBadge = buildInfo.channel == BuildChannel.Beta,
				showInternalBadge = buildInfo.target == BuildTarget.Rotriever,
				topbarInset = occludingTopbarInset,
				isSidebarCollapsed = isSidebarCollapsed,
				onToggleSidebar = onToggleSidebar,
				LayoutOrder = nextLayoutOrder(),
			}),

			ScreenWrapper = React.createElement(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full shrink",
			}, {
				Screen = React.createElement(Screen),
			}),
		}),

		TelemetryConsentDialog = React.createElement(TelemetryConsentDialog),
	})
end

return FlipbookApp

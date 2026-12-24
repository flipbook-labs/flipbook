local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Sift = require("@pkg/Sift")

local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

local e = React.createElement

local noop = function() end

local useSignalState = ReactCharm.useSignalState
local useCallback = React.useCallback

type Props = {
	layoutOrder: number?,
	onPreviewInViewport: (() -> ())?,
	onZoomIn: (() -> ())?,
	onZoomOut: (() -> ())?,
	onViewCode: (() -> ())?,
	onExplorer: (() -> ())?,
}

local function StoryViewNavbar(props: Props)
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)

	local onColorModeChanged = useCallback(function(itemId: string | number)
		userSettingsStore.setStorage(function(prev)
			return Sift.Dictionary.join(prev, {
				colorMode = itemId,
			})
		end)
	end, { userSettingsStore.setStorage })

	return e(Foundation.View, {
		tag = "size-full-0 auto-y row gap-xsmall align-y-center",
		LayoutOrder = props.layoutOrder,
	}, {
		Zoom = e(Foundation.View, {
			tag = "auto-xy row",
			LayoutOrder = nextLayoutOrder(),
		}, {
			Magnify = e(Foundation.IconButton, {
				icon = Foundation.Enums.IconName.MagnifyingGlassPlus,
				onActivated = props.onZoomIn or noop,
				size = Foundation.Enums.InputSize.XSmall,
				LayoutOrder = nextLayoutOrder(),
			}),

			Minify = e(Foundation.IconButton, {
				icon = Foundation.Enums.IconName.MagnifyingGlassMinus,
				onActivated = props.onZoomOut or noop,
				size = Foundation.Enums.InputSize.XSmall,
				LayoutOrder = nextLayoutOrder(),
			}),
		}),

		-- Need to wrap the divider to constrain its height. Without this
		-- the divider will expand to the full height of the viewport
		VerticalDivider = e(Foundation.View, {
			tag = "size-0-800 auto-x",
			LayoutOrder = nextLayoutOrder(),
		}, {
			Divider = e(Foundation.Divider, {
				orientation = Foundation.Enums.DividerOrientation.Vertical,
			}),
		}),

		Explorer = e(Foundation.Button, {
			text = "Explorer",
			size = Foundation.Enums.ButtonSize.XSmall,
			onActivated = props.onExplorer or noop,
			LayoutOrder = nextLayoutOrder(),
		}),

		ViewCode = e(Foundation.Button, {
			text = "View Code",
			size = Foundation.Enums.ButtonSize.XSmall,
			onActivated = props.onViewCode or noop,
			LayoutOrder = nextLayoutOrder(),
		}),

		PreviewInViewport = e(Foundation.Button, {
			text = "Preview in Viewport",
			size = Foundation.Enums.ButtonSize.XSmall,
			onActivated = props.onPreviewInViewport or noop,
			LayoutOrder = nextLayoutOrder(),
		}),

		ColorModeSelection = e(Foundation.Dropdown.Root, {
			size = Foundation.Enums.InputSize.XSmall,
			label = "",
			onItemChanged = onColorModeChanged,
			width = UDim.new(0, 120),
			value = userSettings.colorMode,
			items = {
				{
					id = "system",
					text = "System",
				},
				{
					id = "dark",
					text = "Dark",
				},
				{
					id = "light",
					text = "Light",
				},
			},
			LayoutOrder = nextLayoutOrder(),
		}),
	})
end

return StoryViewNavbar

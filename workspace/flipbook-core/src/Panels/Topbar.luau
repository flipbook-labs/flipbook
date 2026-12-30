local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local LuauPolyfill = require("@pkg/LuauPolyfill")
local React = require("@pkg/React")
local ReactSignals = require("@pkg/ReactCharm")

local AboutView = require("@root/About/AboutView")
local AchievementId = require("@root/Wayfinding/AchievementId")
local AchievementsStore = require("@root/Wayfinding/AchievementsStore")
local EmbedIntoExperienceDialog = require("@root/Embedding/EmbedIntoExperienceDialog")
local FeedbackDialog = require("@root/Feedback/FeedbackDialog")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local QuickstartStore = require("@root/Quickstart/QuickstartStore")
local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local quickstartStories = require("@root/Quickstart/quickstartStories")

local AppMode = FlipbookRuntime.AppMode
local Object = LuauPolyfill.Object

local Badge = Foundation.Badge
local ButtonVariant = Foundation.Enums.ButtonVariant
local Dialog = Foundation.Dialog
local Divider = Foundation.Divider
local Dropdown = Foundation.Dropdown
local IconButton = Foundation.IconButton
local IconName = Foundation.Enums.IconName
local IconPosition = Foundation.Enums.IconPosition
local IconVariant = Foundation.Enums.IconVariant
local InputSize = Foundation.Enums.InputSize
local Menu = Foundation.Menu
local Orientation = Foundation.Enums.Orientation
local PopoverAlign = Foundation.Enums.PopoverAlign
local PopoverSide = Foundation.Enums.PopoverSide
local Tooltip = Foundation.Tooltip
local View = Foundation.View
local ScrollView = Foundation.ScrollView
local withCommonProps = Foundation.Utility.withCommonProps

local useTokens = Foundation.Hooks.useTokens

local e = React.createElement
local useCallback = React.useCallback
local useRef = React.useRef
local useState = React.useState

local useSignalState = ReactSignals.useSignalState

type ItemId = number | string

local THEME_NAME_ITEMS: { Foundation.DropdownItem } = {}
for _, choice in defaultSettings.themeName.choices do
	table.insert(THEME_NAME_ITEMS, { id = choice.name, text = choice.displayName })
end

type TopbarProps = {
	showDevBadge: boolean?,
	showBetaBadge: boolean?,
	showInternalBadge: boolean?,
	topbarInset: Rect?,
	isSidebarCollapsed: boolean?,
	onToggleSidebar: (() -> ())?,
} & Foundation.CommonProps

local function Topbar(props: TopbarProps)
	local helpButtonRef = useRef<<GuiObject?>>(nil)

	local tokens = useTokens()

	local isAboutMenuOpen, setIsAboutMenuOpen = useState(false)
	local isEmbedDialogOpen, setIsEmbedDialogOpen = useState(false)
	local isHelpMenuOpen, setIsHelpMenuOpen = useState(false)
	local isFeedbackDialogOpen, setIsFeedbackDialogOpen = useState(false)

	local flipbookStore = FlipbookStoreContext.use()
	local currentScreen = useSignalState(flipbookStore.navigation.getCurrentScreen)
	local arePreviewActionsDisabled = useSignalState(flipbookStore.story.getArePreviewActionsDisabled)
	local isViewSourceDisabled = useSignalState(flipbookStore.story.getIsViewSourceDisabled)
	local storyMode = flipbookStore.story.getMode()
	local quickstartStore = useSignalState(QuickstartStore.get)
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)

	local hasBadges = props.showDevBadge or props.showBetaBadge or props.showInternalBadge

	local onColorModeChanged = useCallback(function(itemId: ItemId)
		AchievementsStore.get().markCompleted(AchievementId.SwitchedTheme)
		userSettingsStore.setStorage(function(currentValue)
			return Object.assign({}, currentValue, {
				colorMode = itemId,
			})
		end)
	end, { userSettingsStore.setStorage })

	local onThemeNameChanged = useCallback(function(itemId: ItemId)
		AchievementsStore.get().markCompleted(AchievementId.SwitchedTheme)
		userSettingsStore.setStorage(function(currentValue)
			return Object.assign({}, currentValue, {
				themeName = itemId,
			})
		end)
	end, { userSettingsStore.setStorage })

	return e(
		View,
		withCommonProps(props, {
			tag = "align-y-center bg-surface-0 flex-x-between padding-right-medium padding-y-medium row gap-large",
			Size = UDim2.new(
				1,
				0,
				0,
				if props.topbarInset
					then math.max(props.topbarInset.Max.Y, tokens.Size.Size_1400)
					else tokens.Size.Size_1400
			),
		}),
		{
			Actions = e(ScrollView, {
				LayoutOrder = 1,
				tag = "size-full shrink",
				scroll = {
					ScrollingDirection = Enum.ScrollingDirection.X,
					AutomaticCanvasSize = Enum.AutomaticSize.X,
					CanvasSize = UDim2.fromScale(0, 0),
				},
				layout = {
					FillDirection = Enum.FillDirection.Horizontal,
					Padding = UDim.new(0, tokens.Padding.Medium),
				},
			}, {
				SidebarToggle = props.onToggleSidebar ~= nil and e(View, {
					LayoutOrder = 0,
					tag = "auto-x row size-0-full gap-medium align-y-center",
				}, {
					Button = e(Tooltip, {
						LayoutOrder = 1,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = if props.isSidebarCollapsed then "Show Sidebar" else "Hide Sidebar",
					}, {
						Trigger = e(IconButton, {
							icon = {
								name = IconName.Sidebar,
								variant = if props.isSidebarCollapsed then IconVariant.Regular else IconVariant.Filled,
							},
							variant = if props.isSidebarCollapsed
								then ButtonVariant.Utility
								else ButtonVariant.Standard,
							onActivated = props.onToggleSidebar,
							size = InputSize.Small,
						}),
					}),

					Divider = e(Divider, {
						LayoutOrder = 2,
						orientation = Orientation.Vertical,
					}),
				}),

				Zoom = e(View, {
					LayoutOrder = 1,
					tag = "auto-x row size-0-full",
				}, {
					ZoomIn = e(Tooltip, {
						LayoutOrder = 1,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = "Zoom In",
					}, {
						Trigger = e(IconButton, {
							icon = IconName.MagnifyingGlassPlus,
							isDisabled = arePreviewActionsDisabled,
							onActivated = flipbookStore.story.zoomIn,
							size = InputSize.Small,
						}),
					}),

					ZoomOut = e(Tooltip, {
						LayoutOrder = 2,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = "Zoom Out",
					}, {
						Trigger = e(IconButton, {
							icon = IconName.MagnifyingGlassMinus,
							isDisabled = arePreviewActionsDisabled,
							onActivated = flipbookStore.story.zoomOut,
							size = InputSize.Small,
						}),
					}),
				}),

				ZoomDivider = e(Divider, {
					LayoutOrder = 2,
					orientation = Orientation.Vertical,
				}),

				Views = e(View, {
					LayoutOrder = 3,
					tag = "auto-x row size-0-full",
				}, {
					Source = e(Tooltip, {
						LayoutOrder = 1,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = "View Source Code",
					}, {
						Trigger = e(IconButton, {
							icon = IconName.Code,
							isDisabled = isViewSourceDisabled,
							onActivated = flipbookStore.story.viewCode,
							size = InputSize.Small,
						}),
					}),

					Viewport = storyMode == AppMode.PluginWidget and e(Tooltip, {
						LayoutOrder = 2,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = "Preview in Viewport",
					}, {
						Trigger = e(IconButton, {
							icon = IconName.Eye,
							isDisabled = arePreviewActionsDisabled,
							onActivated = flipbookStore.story.viewportPreview,
							size = InputSize.Small,
						}),
					}),

					Explorer = e(Tooltip, {
						LayoutOrder = 3,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = "View in Explorer",
					}, {
						Trigger = e(IconButton, {
							icon = IconName.MagnifyingGlass,
							isDisabled = arePreviewActionsDisabled,
							onActivated = flipbookStore.story.viewExplorer,
							size = InputSize.Small,
						}),
					}),
				}),

				ViewsDivider = e(Divider, {
					LayoutOrder = 4,
					orientation = Orientation.Vertical,
				}),

				ColorMode = e(Dropdown.Root, {
					LayoutOrder = 5,
					items = {
						{ id = "system", text = "System" },
						{ id = "dark", text = "Dark" },
						{ id = "light", text = "Light" },
					},
					label = "",
					onItemChanged = onColorModeChanged,
					placeholder = "Color mode",
					size = InputSize.Small,
					value = userSettings.colorMode,
					width = UDim.new(0, 160),
				}),

				ThemeName = e(Dropdown.Root, {
					LayoutOrder = 6,
					items = THEME_NAME_ITEMS,
					label = "",
					onItemChanged = onThemeNameChanged,
					placeholder = "Theme",
					size = InputSize.Small,
					value = userSettings.themeName,
					width = UDim.new(0, 160),
				}),
			}),

			Support = e(View, {
				LayoutOrder = 2,
				tag = "auto-x row size-0-full gap-small align-y-center",
			}, {
				BadgeCluster = hasBadges and e(View, {
					LayoutOrder = 1,
					tag = "auto-xy row gap-xsmall",
				}, {
					DevBadge = if props.showDevBadge
						then e(Badge, {
							LayoutOrder = 1,
							text = "Development",
							icon = IconName.Code,
							variant = Foundation.Enums.BadgeVariant.Neutral,
							size = Foundation.Enums.InputSize.Small,
						})
						else nil,

					BetaBadge = if props.showBetaBadge
						then e(Badge, {
							LayoutOrder = 2,
							text = "Beta",
							icon = {
								name = IconName.LabBeaker,
								variant = IconVariant.Filled,
								position = IconPosition.Left,
							},
							variant = Foundation.Enums.BadgeVariant.Contrast,
							size = Foundation.Enums.InputSize.Small,
						})
						else nil,

					InternalBadge = if props.showInternalBadge
						then e(Badge, {
							LayoutOrder = 3,
							text = "Internal",
							icon = IconName.Tilt,
							variant = Foundation.Enums.BadgeVariant.Contrast,
							size = Foundation.Enums.InputSize.Small,
						})
						else nil,
				}),

				SupportCluster = e(View, {
					LayoutOrder = 2,
					tag = "auto-xy row gap-xsmall",
				}, {
					EmbedIntoExperience = storyMode ~= AppMode.EmbeddedClient and e(Tooltip, {
						LayoutOrder = 1,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = "Embed into Experience",
					}, {
						Trigger = e(IconButton, {
							icon = IconName.SquareBooks,
							onActivated = function()
								setIsEmbedDialogOpen(true)
							end,
							size = InputSize.Small,
						}),
					}),

					Help = e(Tooltip, {
						LayoutOrder = 2,
						align = PopoverAlign.Center,
						side = PopoverSide.Bottom,
						title = "Help",
					}, {
						Trigger = e(IconButton, {
							icon = IconName.CircleQuestion,
							onActivated = function()
								setIsHelpMenuOpen(true)
							end,
							ref = helpButtonRef,
							size = InputSize.Small,
						}),
					}),

					Settings = e(Tooltip, {
						LayoutOrder = 3,
						align = PopoverAlign.End,
						side = PopoverSide.Bottom,
						title = "Settings",
					}, {
						Trigger = e(IconButton, {
							icon = {
								name = IconName.Gear,
								variant = if currentScreen == "Settings"
									then IconVariant.Filled
									else IconVariant.Regular,
							},
							onActivated = function()
								if currentScreen ~= "Settings" then
									flipbookStore.navigation.navigateTo("Settings")
								else
									flipbookStore.navigation.navigateTo("Home")
								end
							end,
							size = InputSize.Small,
						}),
					}),
				}),
			}),

			AboutMenu = isAboutMenuOpen and e(Dialog.Root, {
				disablePortal = false,
				hasBackdrop = true,
				onClose = function()
					setIsAboutMenuOpen(false)
				end,
			}, {
				Title = e(Dialog.Title, {
					text = "About",
				}),

				Content = e(Dialog.Content, nil, {
					View = e(AboutView),
				}),
			}),

			EmbedIntoExperienceDialog = if isEmbedDialogOpen
				then e(EmbedIntoExperienceDialog, {
					onClose = function()
						setIsEmbedDialogOpen(false)
					end,
				})
				else nil,

			FeedbackDialog = if isFeedbackDialogOpen
				then React.createElement(FeedbackDialog, {
					onClose = function()
						setIsFeedbackDialogOpen(false)
					end,
				})
				else nil,

			HelpMenu = e(Menu, {
				anchorRef = helpButtonRef,
				isOpen = isHelpMenuOpen,
				items = {
					{
						id = "GettingStarted",
						text = "Getting Started checklist",
						onActivated = function()
							AchievementsStore.get().showChecklist()
							setIsHelpMenuOpen(false)
						end,
					},
					{
						id = "ShowQuickstart",
						text = "Show Quickstart",
						onActivated = function()
							quickstartStore.show()
							flipbookStore.openVirtualStory(quickstartStories.getFirst())
							setIsHelpMenuOpen(false)
						end,
					},
					{
						id = "About",
						text = "About",
						onActivated = function()
							setIsAboutMenuOpen(true)
							setIsHelpMenuOpen(false)
						end,
					},
					{
						id = "Feedback",
						text = "Send feedback",
						onActivated = function()
							setIsFeedbackDialogOpen(true)
							setIsHelpMenuOpen(false)
						end,
					},
					{
						id = "Logs",
						text = "Logs",
						onActivated = function()
							if currentScreen ~= "Settings" then
								flipbookStore.navigation.navigateTo("Logs")
							else
								flipbookStore.navigation.navigateTo("Home")
							end
							setIsHelpMenuOpen(false)
						end,
					},
				},
				onPressedOutside = function()
					setIsHelpMenuOpen(function(currentValue)
						return not currentValue
					end)
				end,
			}),
		}
	)
end

return React.memo(Topbar)

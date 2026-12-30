local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local QuickstartStore = require("@root/Quickstart/QuickstartStore")
local Screen = require("@root/Navigation/Screen")
local Sidebar = require("@root/Panels/Sidebar")
local Topbar = require("@root/Panels/Topbar")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local quickstartStories = require("@root/Quickstart/quickstartStories")

local AppMode = FlipbookRuntime.AppMode
local Button = Foundation.Button
local ButtonSize = Foundation.Enums.ButtonSize
local ButtonVariant = Foundation.Enums.ButtonVariant
local ConsentState = Telemetry.ConsentState
local Divider = Foundation.Divider
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

type HarnessProps = {
	colorMode: Foundation.ColorMode?,
	themeName: Foundation.ThemeName?,
	overlayGui: GuiBase2d?,
}

local function QuickstartHarness(props: HarnessProps)
	local storyOpenedCount, setStoryOpenedCount = useState(0)

	local plugin, store = useMemo(function()
		local mockPlugin = MockPlugin.new()
		local savedConsent: string? = nil
		local telemetry = Telemetry.create({
			context = {
				buildVersion = "story",
				buildChannel = "dev",
				buildHash = "story",
			},
			storage = {
				read = function()
					return savedConsent
				end,
				write = function(value: string)
					savedConsent = value
				end,
			},
			transport = function(envelope)
				if envelope.eventName == "StoryOpened" then
					setStoryOpenedCount(function(prev)
						return prev + 1
					end)
				end
			end,
		})
		telemetry.setConsent(ConsentState.Granted)

		local createdStore = createFlipbookStore({
			mode = AppMode.PluginWidget,
			plugin = mockPlugin,
			telemetry = telemetry,
		})

		return mockPlugin, createdStore
	end, {})

	local quickstartStore = useSignalState(QuickstartStore.get)
	local isDismissed = useSignalState(quickstartStore.getIsDismissed)
	local isViewSourceDisabled = useSignalState(store.story.getIsViewSourceDisabled)
	local arePreviewActionsDisabled = useSignalState(store.story.getArePreviewActionsDisabled)

	useEffect(function()
		quickstartStore.show()
		store.openVirtualStory(quickstartStories.getFirst())
	end, { quickstartStore, store } :: { unknown })

	return e(ContextProviders, {
		plugin = plugin,
		store = store,
		colorMode = props.colorMode,
		themeName = props.themeName,
		overlayGui = props.overlayGui,
	}, {
		App = e(View, {
			tag = "size-full col bg-surface-100",
		}, {
			StatusBar = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y row align-y-center flex-x-between gap-small padding-x-medium padding-y-small bg-surface-0",
			}, {
				Info = e(Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y shrink text-align-x-left text-caption-medium content-muted",
					Text = `StoryOpened telemetry: {storyOpenedCount} | View Source: {if isViewSourceDisabled
						then "Disabled"
						else "Enabled"} | Preview actions: {if arePreviewActionsDisabled
						then "Disabled"
						else "Enabled"}`,
				}),

				DismissToggle = e(Button, {
					LayoutOrder = 2,
					text = if isDismissed then "Restore Quickstart" else "Dismiss Quickstart",
					variant = ButtonVariant.Standard,
					size = ButtonSize.Small,
					onActivated = function()
						if isDismissed then
							quickstartStore.show()
							store.openVirtualStory(quickstartStories.getFirst())
						else
							quickstartStore.dismiss()
							store.openStory(nil, nil)
						end
					end,
				}),
			}),

			StatusDivider = e(Divider, {
				LayoutOrder = 2,
			}),

			Body = e(View, {
				LayoutOrder = 3,
				tag = "size-full shrink row",
			}, {
				SidebarContainer = e(View, {
					LayoutOrder = 1,
					Size = UDim2.new(0, 220, 1, 0),
				}, {
					Sidebar = e(Sidebar),
				}),

				Main = e(View, {
					LayoutOrder = 2,
					tag = "size-full shrink col bg-surface-200",
				}, {
					Topbar = e(Topbar, {
						LayoutOrder = 1,
					}),

					ScreenContainer = e(View, {
						LayoutOrder = 2,
						tag = "size-full shrink",
					}, {
						Screen = e(Screen),
					}),
				}),
			}),
		}),
	})
end

return {
	summary = "Virtual Quickstart storybook mounted in Flipbook's sidebar with self-teaching Controls, Themes, and Journeys stories, View Source disabled, and zero DataModel mutation.",
	react = React,
	reactRoblox = ReactRoblox,
	story = function(props: {
		colorMode: Foundation.ColorMode?,
		themeName: Foundation.ThemeName?,
		container: GuiBase2d?,
	})
		return e(QuickstartHarness, {
			colorMode = props.colorMode,
			themeName = props.themeName,
			overlayGui = props.container,
		})
	end,
	journeys = {
		exploreVirtualQuickstartStories = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Welcome to Flipbook")
				j.expectText("StoryOpened telemetry: 0 | View Source: Disabled | Preview actions: Enabled")

				j.clickText("Add step")
				j.expectText("Preview score: 1 (step +1)")

				j.clickText("2. Themes & Color Modes")
				j.expectText("Theme & Color Mode Preview")
				j.clickText("Switch to compact density")
				j.expectText("Switch to comfortable density")

				j.clickText("3. Story Journeys")
				j.expectText("Hello, Creator!")
				j.clickText("Record click")
				j.expectText("Clicks recorded: 1")
				j.expectText("StoryOpened telemetry: 0 | View Source: Disabled | Preview actions: Enabled")
			end,
		}),

		dismissAndReopenQuickstart = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Welcome to Flipbook")
				j.clickText("Dismiss Quickstart")
				j.expectText("Restore Quickstart")
				j.expectText("Select a story to preview it")

				j.clickText("Restore Quickstart")
				j.expectText("Welcome to Flipbook")
			end,
		}),
	},
}

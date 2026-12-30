local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local ContextProviders = require("@root/Common/ContextProviders")
local TelemetryConsentBanner = require("./TelemetryConsentBanner")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")

local AppMode = FlipbookRuntime.AppMode
local Button = Foundation.Button
local ButtonSize = Foundation.Enums.ButtonSize
local ButtonVariant = Foundation.Enums.ButtonVariant
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useMemo = React.useMemo
local useRef = React.useRef
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

type Pluginlike = FlipbookRuntime.Pluginlike

type StoryHarnessProps = {
	simulateSaveError: boolean,
	colorMode: Foundation.ColorMode?,
	themeName: Foundation.ThemeName?,
	overlayGui: GuiBase2d?,
}

local function BannerStoryHarness(props: StoryHarnessProps)
	local shouldFailSaveRef = useRef(props.simulateSaveError)
	shouldFailSaveRef.current = props.simulateSaveError

	local clickCount, setClickCount = useState(0)
	local capturedEvents, setCapturedEvents = useState<<{ string }>>({})

	local store, plugin = useMemo(function()
		local savedSettings: { [string]: unknown } = {}
		local mockPlugin: Pluginlike = {
			GetMouse = function()
				return nil :: never
			end,
			GetSetting = function(_self, key: string)
				return savedSettings[key]
			end,
			SetSetting = function(_self, key: string, value: unknown)
				if shouldFailSaveRef.current then
					error("simulated plugin settings write failure")
				end
				savedSettings[key] = value
			end,
			OpenScript = function() end,
		}

		local telemetry = Telemetry.create({
			context = {
				buildVersion = "story",
				buildChannel = "dev",
				buildHash = "story",
			},
			storage = {
				read = function()
					return mockPlugin:GetSetting("telemetryConsent")
				end,
				write = function(value: string)
					mockPlugin:SetSetting("telemetryConsent", value)
				end,
			},
			transport = function(envelope)
				setCapturedEvents(function(prev)
					local nextEvents = table.clone(prev)
					table.insert(nextEvents, envelope.eventName)
					return nextEvents
				end)
			end,
		})

		local createdStore = createFlipbookStore({
			mode = AppMode.PluginWidget,
			plugin = mockPlugin,
			telemetry = telemetry,
		})

		return createdStore, mockPlugin
	end, {})

	local consent = useSignalState(store.telemetry.getConsent)

	return e(ContextProviders, {
		plugin = plugin,
		store = store,
		colorMode = props.colorMode,
		themeName = props.themeName,
		overlayGui = props.overlayGui,
	}, {
		Workspace = e(View, {
			tag = "size-full col bg-surface-100",
		}, {
			PreviewArea = e(View, {
				LayoutOrder = 1,
				tag = "size-full shrink col align-x-center align-y-center gap-medium padding-large bg-surface-200",
			}, {
				Heading = e(Text, {
					LayoutOrder = 1,
					tag = "auto-xy text-heading-medium content-emphasis",
					Text = "Workspace stays interactive",
				}),

				ConsentStatus = e(Text, {
					LayoutOrder = 2,
					tag = "auto-xy text-body-medium content-muted",
					Text = `Consent: {consent}`,
				}),

				EventsStatus = e(Text, {
					LayoutOrder = 3,
					tag = "auto-xy text-body-small content-muted",
					Text = `Events: {if #capturedEvents > 0 then table.concat(capturedEvents, ", ") else "none"}`,
				}),

				ClicksStatus = e(Text, {
					LayoutOrder = 4,
					tag = "auto-xy text-body-small content-muted",
					Text = `Workspace clicks: {clickCount}`,
				}),

				InteractButton = e(Button, {
					LayoutOrder = 5,
					text = "Interact with workspace",
					variant = ButtonVariant.Standard,
					size = ButtonSize.Small,
					onActivated = function()
						setClickCount(function(prev)
							return prev + 1
						end)
					end,
				}),
			}),

			Banner = e(TelemetryConsentBanner, {
				LayoutOrder = 2,
			}),
		}),
	})
end

return {
	summary = "Non-blocking cold-start telemetry opt-in footer banner that lets first-time users interact with Flipbook immediately while preserving explicit consent.",
	react = React,
	reactRoblox = ReactRoblox,
	controls = {
		simulateSaveError = false,
	},
	story = function(props: {
		controls: { simulateSaveError: boolean },
		colorMode: Foundation.ColorMode?,
		themeName: Foundation.ThemeName?,
		container: GuiBase2d?,
	})
		return e(BannerStoryHarness, {
			simulateSaveError = props.controls.simulateSaveError,
			colorMode = props.colorMode,
			themeName = props.themeName,
			overlayGui = props.container,
		})
	end,
	journeys = {
		optIn = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Help improve Flipbook")
				j.expectText("Consent: Unknown")

				j.step("Interact with workspace while banner is visible", function()
					j.clickText("Interact with workspace")
					j.expectText("Workspace clicks: 1")
				end)

				j.clickText("Share usage data")
				j.expectTextGone("Help improve Flipbook")
				j.expectText("Consent: Granted")
				j.expectText("Events: TelemetryOptedIn")
			end,
		}),

		decline = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.expectText("Help improve Flipbook")
				j.clickText("No thanks")
				j.expectTextGone("Help improve Flipbook")
				j.expectText("Consent: Denied")
				j.expectText("Events: none")
			end,
		}),

		saveErrorRecovery = FlipbookJourneys.journey({
			startTime = 0.25,
			play = function(j)
				j.setControl("simulateSaveError", true)
				j.clickText("Share usage data")
				j.expectText("Flipbook couldn't save your choice. Try again.")
				j.expectText("Consent: Unknown")

				j.setControl("simulateSaveError", false)
				j.clickText("Share usage data")
				j.expectTextGone("Help improve Flipbook")
				j.expectText("Consent: Granted")
				j.expectText("Events: TelemetryOptedIn")
			end,
		}),
	},
}

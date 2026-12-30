local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")

local AppMode = FlipbookRuntime.AppMode
local Button = Foundation.Button
local ButtonSize = Foundation.Enums.ButtonSize
local ButtonVariant = Foundation.Enums.ButtonVariant
local ConsentState = Telemetry.ConsentState
local Divider = Foundation.Divider
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useCallback = React.useCallback
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

export type Props = {
	layoutOrder: number?,
}

local function TelemetryConsentBanner(props: Props): React.Node?
	local flipbookStore = FlipbookStoreContext.use()
	local consent = useSignalState(flipbookStore.telemetry.getConsent)
	local isLoading = useSignalState(flipbookStore.telemetry.getIsLoading)
	local isSaving, setIsSaving = useState(false)
	local didSaveFail, setDidSaveFail = useState(false)

	local saveDecision = useCallback(function(decision: Telemetry.ConsentDecision)
		if isSaving then
			return
		end

		setIsSaving(true)
		task.spawn(function()
			local saved = flipbookStore.telemetry.setConsent(decision)
			if saved and decision == ConsentState.Granted then
				flipbookStore.telemetry.capture({
					eventName = "TelemetryOptedIn",
				})
			end

			setDidSaveFail(not saved)
			setIsSaving(false)
		end)
	end, { flipbookStore.telemetry, isSaving } :: { unknown })

	local onAllow = useCallback(function()
		saveDecision(ConsentState.Granted)
	end, { saveDecision })

	local onDecline = useCallback(function()
		saveDecision(ConsentState.Denied)
	end, { saveDecision })

	if flipbookStore.story.getMode() == AppMode.EmbeddedClient or isLoading then
		return nil
	end

	if consent ~= ConsentState.Unknown and not didSaveFail then
		return nil
	end

	return e(View, {
		LayoutOrder = props.layoutOrder,
		tag = "size-full-0 auto-y col bg-surface-0",
	}, {
		Divider = e(Divider, {
			LayoutOrder = 1,
		}),

		Content = e(View, {
			LayoutOrder = 2,
			tag = "size-full-0 auto-y row align-y-center flex-x-between gap-medium padding-x-large padding-y-medium",
		}, {
			Copy = e(View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y shrink col gap-xsmall",
			}, {
				Title = e(Text, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y text-align-x-left text-title-small content-emphasis text-wrap",
					Text = "Help improve Flipbook",
				}),

				Description = e(Text, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y text-align-x-left text-body-small content-muted text-wrap",
					Text = "Share anonymous usage data? No personal data or story content is collected, and you can change this anytime in Settings.",
				}),

				SaveError = if didSaveFail
					then e(Text, {
						LayoutOrder = 3,
						tag = "size-full-0 auto-y text-align-x-left text-body-small content-alert text-wrap",
						Text = "Flipbook couldn't save your choice. Try again.",
					})
					else nil,
			}),

			Actions = e(View, {
				LayoutOrder = 2,
				tag = "auto-xy row align-y-center gap-small",
			}, {
				Decline = e(Button, {
					LayoutOrder = 1,
					text = "No thanks",
					variant = ButtonVariant.Standard,
					size = ButtonSize.Small,
					isDisabled = isSaving,
					onActivated = onDecline,
				}),

				Allow = e(Button, {
					LayoutOrder = 2,
					text = "Share usage data",
					variant = ButtonVariant.Emphasis,
					size = ButtonSize.Small,
					isDisabled = isSaving,
					onActivated = onAllow,
				}),
			}),
		}),
	})
end

return TelemetryConsentBanner

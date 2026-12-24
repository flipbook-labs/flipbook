local Charm = require("@pkg/Charm")
local FlipbookAgents = require("@workspace/flipbook-agents/src")
local Telemetry = require("@workspace/flipbook-telemetry/src")

local AppMode = require("@root/AppMode")
local types = require("@root/types")

local ConsentState = Telemetry.ConsentState

type AppHandle = types.AppHandle
type PluginHostOptions = types.PluginHostOptions
type Pluginlike = types.Pluginlike

local function createFlipbookPlugin(
	plugin: Pluginlike,
	widget: DockWidgetPluginGui,
	options: PluginHostOptions
): AppHandle
	local connections: { RBXScriptConnection } = {}
	local agentController = FlipbookAgents.createAgentController(widget)
	local cleanupAgentGateway = FlipbookAgents.createAgentGateway(agentController)
	local app = options.createApp(widget, {
		plugin = plugin,
		overlayGui = widget :: GuiBase2d,
		mode = AppMode.PluginWidget,
		agentController = agentController,
		telemetry = options.telemetry,
		-- The React tree stays mounted for agent discovery, so widget visibility
		-- owns session telemetry instead of the app lifecycle.
		trackLifecycleTelemetry = false,
	})
	local isMounted = false
	local isVisible = widget.Enabled
	local hasReportedOpen = false

	local function reportOpenIfNeeded()
		if isVisible and not hasReportedOpen then
			hasReportedOpen = options.telemetry.capture({
				eventName = "AppOpened",
			})
		end
	end

	local function mount()
		if not isMounted then
			isMounted = true
			app.mount()
		end
	end

	table.insert(
		connections,
		widget:GetPropertyChangedSignal("Enabled"):Connect(function()
			if widget.Enabled ~= isVisible then
				isVisible = widget.Enabled
				if isVisible then
					hasReportedOpen = false
					reportOpenIfNeeded()
				else
					hasReportedOpen = false
					options.telemetry.capture({
						eventName = "AppClosed",
					})
				end
			end
		end)
	)

	-- Consent can load or be granted while the widget is already open, so
	-- report the open session as soon as collection turns on.
	local stopWatchingConsent = Charm.subscribe(options.telemetry.getConsent, function(consent)
		if consent == ConsentState.Granted then
			reportOpenIfNeeded()
		end
	end)

	local function unmount()
		if isMounted then
			isMounted = false
			app.unmount()
		end
	end

	if options.button ~= nil then
		table.insert(
			connections,
			options.button.Click:Connect(function()
				widget.Enabled = not widget.Enabled
			end)
		)

		table.insert(
			connections,
			widget:GetPropertyChangedSignal("Enabled"):Connect(function()
				options.button:SetActive(widget.Enabled)
			end)
		)
	end

	-- Agent discovery must remain available while the widget is hidden.
	mount()
	if isVisible then
		reportOpenIfNeeded()
	end

	local function destroy()
		stopWatchingConsent()
		cleanupAgentGateway()
		unmount()
		if isVisible then
			isVisible = false
			hasReportedOpen = false
			options.telemetry.capture({
				eventName = "AppClosed",
			})
		end

		for _, connection in connections do
			connection:Disconnect()
		end
	end

	return {
		mount = mount,
		unmount = unmount,
		destroy = destroy,
	}
end

return createFlipbookPlugin

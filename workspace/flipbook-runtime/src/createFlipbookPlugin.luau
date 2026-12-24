local FlipbookAgents = require("@workspace/flipbook-agents/src")

local AppMode = require("@root/AppMode")
local types = require("@root/types")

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

	local function fireLifecycleEvent(eventName: "AppOpened" | "AppClosed")
		if eventName == "AppOpened" then
			options.telemetry.capture({
				eventName = "AppOpened",
			})
		else
			options.telemetry.capture({
				eventName = "AppClosed",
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
				fireLifecycleEvent(if isVisible then "AppOpened" else "AppClosed")
			end
		end)
	)

	local function unmount()
		if isMounted then
			isMounted = false
			app.unmount()
		end
	end

	local function reload()
		isMounted = true
		app.reload()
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
		fireLifecycleEvent("AppOpened")
	end

	local function destroy()
		cleanupAgentGateway()
		unmount()
		if isVisible then
			isVisible = false
			fireLifecycleEvent("AppClosed")
		end

		for _, connection in connections do
			connection:Disconnect()
		end
	end

	return {
		mount = mount,
		unmount = unmount,
		reload = reload,
		destroy = destroy,
	}
end

return createFlipbookPlugin

local StarterGui = game:GetService("StarterGui")

local FlipbookAgents = require("@workspace/flipbook-agents/src")

local AppMode = require("@root/AppMode")
local createPluginAppSurface = require("@root/createPluginAppSurface")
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

	-- In the viewport, the app goes in StarterGui because Studio MCP's screen_capture leaves
	-- out anything under CoreGui.
	local surface = createPluginAppSurface(widget, StarterGui, function(isVisible)
		fireLifecycleEvent(if isVisible then "AppOpened" else "AppClosed")
	end)
	local agentController = FlipbookAgents.createAgentController(widget, surface)
	local cleanupAgentGateway = FlipbookAgents.createAgentGateway(agentController)
	local app = options.createApp(surface.container, {
		plugin = plugin,
		overlayGui = surface.container :: GuiBase2d,
		mode = AppMode.PluginWidget,
		agentController = agentController,
		telemetry = options.telemetry,
		-- The React tree stays mounted for agent discovery, so surface visibility
		-- owns session telemetry instead of the app lifecycle.
		trackLifecycleTelemetry = false,
	})
	local isMounted = false

	local function mount()
		if not isMounted then
			isMounted = true
			app.mount()
		end
	end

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
				if surface.getName() == "viewport" then
					surface.openWidget()
				else
					widget.Enabled = not widget.Enabled
				end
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
	if surface.isVisible() then
		fireLifecycleEvent("AppOpened")
	end

	local function destroy()
		cleanupAgentGateway()
		unmount()
		if surface.isVisible() then
			fireLifecycleEvent("AppClosed")
		end
		surface.destroy()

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

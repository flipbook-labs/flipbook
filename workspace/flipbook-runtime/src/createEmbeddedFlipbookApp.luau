local FlipbookAgents = require("@workspace/flipbook-agents/src")

local AppMode = require("@root/AppMode")
local types = require("@root/types")

type AppHandle = types.AppHandle
type EmbeddedHostOptions = types.EmbeddedHostOptions
type LaunchData = types.LaunchData

local function createEmbeddedFlipbookApp(
	screenGui: ScreenGui,
	launchData: LaunchData?,
	options: EmbeddedHostOptions
): AppHandle
	assert(screenGui.Parent ~= nil, "embedded ScreenGui must be parented")

	local agentController = FlipbookAgents.createAgentController(screenGui)
	local app = options.createApp(screenGui, {
		launchData = launchData,
		overlayGui = screenGui :: GuiBase2d,
		mode = AppMode.EmbeddedClient,
		agentController = agentController,
	})

	app.mount()
	local cleanupAgentGateway = FlipbookAgents.createEmbeddedAgentGateway(agentController, screenGui.Parent :: Instance)

	local function destroy()
		cleanupAgentGateway()
		app.destroy()
	end

	return {
		mount = app.mount,
		unmount = app.unmount,
		reload = app.reload,
		destroy = destroy,
	}
end

return createEmbeddedFlipbookApp

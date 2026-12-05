local AppMode = require("@root/Enums/AppMode")
local FlipbookAgents = require("@workspace/flipbook-agents/src")
local createFlipbookApp = require("@root/createFlipbookApp")
local types = require("@root/Embedding/types")

type LaunchData = types.LaunchData

local function createEmbeddedFlipbookApp(screenGui: ScreenGui, launchData: LaunchData?)
	assert(screenGui.Parent ~= nil, "embedded ScreenGui must be parented")

	local agentController = FlipbookAgents.createAgentController(screenGui)
	local app = createFlipbookApp(screenGui, {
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

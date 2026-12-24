local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

local createFlipbookApp = require("@root/createFlipbookApp")

type LaunchData = FlipbookRuntime.LaunchData

local function createEmbeddedFlipbookApp(screenGui: ScreenGui, launchData: LaunchData?)
	return FlipbookRuntime.createEmbeddedFlipbookApp(screenGui, launchData, {
		createApp = createFlipbookApp,
	})
end

return createEmbeddedFlipbookApp

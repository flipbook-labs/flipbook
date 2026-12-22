local FlipbookBackend = require("@workspace/flipbook-backend/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

local createFlipbookApp = require("@root/createFlipbookApp")
local logCallbacks = require("@root/Common/logCallbacks")

type Pluginlike = FlipbookRuntime.Pluginlike

local function createFlipbookPlugin(plugin: Pluginlike, widget: DockWidgetPluginGui, button: PluginToolbarButton?)
	-- Each telemetry client keeps its own consent in memory. The app uses this one
	-- too, so a choice made in its consent dialog or Settings also covers the
	-- AppOpened and AppClosed events sent here.
	local telemetry = FlipbookBackend.createTelemetry(FlipbookRuntime.AppMode.PluginWidget, plugin, {
		log = logCallbacks,
	})

	return FlipbookRuntime.createFlipbookPlugin(plugin, widget, {
		createApp = createFlipbookApp,
		telemetry = telemetry,
		button = button,
	})
end

return createFlipbookPlugin

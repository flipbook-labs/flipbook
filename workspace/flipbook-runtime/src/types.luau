local FlipbookAgents = require("@workspace/flipbook-agents/src")
local Telemetry = require("@workspace/flipbook-telemetry/src")

local AppMode = require("@root/AppMode")
local BuildChannel = require("@root/BuildChannel")
local BuildTarget = require("@root/BuildTarget")

type AgentController = FlipbookAgents.AgentController
type TelemetryClient = Telemetry.TelemetryClient

export type AppMode = AppMode.AppMode
export type BuildChannel = BuildChannel.BuildChannel
export type BuildTarget = BuildTarget.BuildTarget

export type BuildInfo = {
	version: string,
	channel: string,
	hash: string,
	target: string,
}

export type LogConfig = {
	logLevel: string?,
	isOutputLoggingEnabled: boolean,
}

--[[
	Mimics the Studio Plugin interface enough for Flipbook to run both as a
	plugin and as an embedded experience client without depending on the real
	Plugin object. Keep member signatures aligned with Studio's Plugin class:
	https://create.roblox.com/docs/en-us/reference/engine/classes/Plugin
]]
export type Pluginlike = {
	GetMouse: (self: Pluginlike) -> PluginMouse,
	GetSetting: (self: Pluginlike, settingName: string) -> unknown,
	OpenScript: (self: Pluginlike, script: LuaSourceContainer, lineNumber: number?) -> (),
	SetSetting: (self: Pluginlike, settingName: string, value: unknown) -> (),
}

export type LaunchData = {
	-- Prepopulates the sidebar search so preview viewers can find stories relevant to the pull request.
	search: string?,
	-- Opens a single story immediately by its sidebar-relative path when the pull request is focused on it.
	story: string?,
}

export type AppHandle = {
	mount: () -> (),
	unmount: () -> (),
	reload: () -> (),
	destroy: () -> (),
}

export type AppMountOptions = {
	launchData: LaunchData?,
	plugin: Pluginlike?,
	overlayGui: GuiBase2d?,
	mode: AppMode?,
	agentController: AgentController?,
	telemetry: TelemetryClient?,
	trackLifecycleTelemetry: boolean?,
}

export type CreateApp = (container: GuiBase2d, options: AppMountOptions?) -> AppHandle

export type PluginHostOptions = {
	createApp: CreateApp,
	telemetry: TelemetryClient,
	button: PluginToolbarButton?,
}

export type EmbeddedHostOptions = {
	createApp: CreateApp,
}

return nil

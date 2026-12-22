local AppMode = require("@root/AppMode")
local constants = require("@root/constants")
local createEmbeddedFlipbookApp = require("@root/createEmbeddedFlipbookApp")
local createFlipbookPlugin = require("@root/createFlipbookPlugin")
local defaultPlugin = require("@root/defaultPlugin")
local embedFlipbookRuntime = require("@root/embedFlipbookRuntime")
local parseLaunchData = require("@root/parseLaunchData")
local types = require("@root/types")

export type AppHandle = types.AppHandle
export type AppMode = types.AppMode
export type AppMountOptions = types.AppMountOptions
export type CreateApp = types.CreateApp
export type EmbeddedHostOptions = types.EmbeddedHostOptions
export type LaunchData = types.LaunchData
export type PluginHostOptions = types.PluginHostOptions
export type Pluginlike = types.Pluginlike

return table.freeze({
	AppMode = AppMode,
	FLIPBOOK_RUNTIME_TAG = constants.FLIPBOOK_RUNTIME_TAG,
	defaultPlugin = defaultPlugin,
	createFlipbookPlugin = createFlipbookPlugin,
	createEmbeddedFlipbookApp = createEmbeddedFlipbookApp,
	embedFlipbookRuntime = embedFlipbookRuntime,
	parseLaunchData = parseLaunchData,
})

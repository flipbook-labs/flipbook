local createPluginSettingsStore = require("@root/createPluginSettingsStore")
local getAncestors = require("@root/getAncestors")
local getInstanceFromPath = require("@root/getInstanceFromPath")
local getInstancePath = require("@root/getInstancePath")
local tryGetService = require("@root/tryGetService")
local types = require("@root/types")

export type Getter<T> = types.Getter<T>
export type LogCallbacks = types.LogCallbacks
export type PluginSettingsStore<T> = types.PluginSettingsStore<T>
export type PluginSettingsStoreOptions<T> = types.PluginSettingsStoreOptions<T>
export type Setter<T> = types.Setter<T>
export type Update<T> = types.Update<T>

return table.freeze({
	createPluginSettingsStore = createPluginSettingsStore,
	getAncestors = getAncestors,
	getInstanceFromPath = getInstanceFromPath,
	getInstancePath = getInstancePath,
	tryGetService = tryGetService,
})

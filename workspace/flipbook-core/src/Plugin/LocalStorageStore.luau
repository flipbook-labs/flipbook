local Charm = require("@pkg/Charm")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local t = require("@pkg/t")

local PluginStore = require("@root/Plugin/PluginStore")
local logCallbacks = require("@root/Common/logCallbacks")

export type LocalStorageStore = {
	lastOpenedStoryId: string?,
	lastOpenedStoryPath: string?,
	lastOpenedStorybookPath: string?,
	pinnedInstancePaths: { string }?,
}

local defaultValue: LocalStorageStore = {}

local validate = t.interface({
	lastOpenedStoryId = t.optional(t.string),
	lastOpenedStoryPath = t.optional(t.string),
	lastOpenedStorybookPath = t.optional(t.string),
	pinnedInstancePaths = t.optional(t.array(t.string)),
})

-- Initialize the store eagerly at module level so createPluginSettingsStore's
-- internal Charm.effect is a top-level effect, not one nested inside a computed.
local get = Charm.signal(FlipbookStorage.createPluginSettingsStore({
	storageKey = "FlipbookLocalStorage",
	defaultValue = defaultValue,
	validate = validate,
	getPlugin = function()
		return PluginStore.get().getPlugin()
	end,
	log = logCallbacks,
}))

return {
	get = get,
}

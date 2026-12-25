local Charm = require("@pkg/Charm")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Sift = require("@pkg/Sift")
local t = require("@pkg/t")

local PluginStore = require("@root/Plugin/PluginStore")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local logCallbacks = require("@root/Common/logCallbacks")

export type UserSettings = {
	discoveryPaths: { string },
	rememberLastOpenedStory: boolean,
	colorMode: string,
	themeName: string,
	sidebarWidth: number,
	controlsHeight: number,
}

local defaultValue: UserSettings = {
	discoveryPaths = defaultSettings.discoveryPaths.value,
	rememberLastOpenedStory = defaultSettings.rememberLastOpenedStory.value,
	colorMode = defaultSettings.colorMode.choices[1].name,
	themeName = defaultSettings.themeName.choices[1].name,
	sidebarWidth = defaultSettings.sidebarWidth.value,
	controlsHeight = defaultSettings.controlsHeight.value,
}

local validate = t.interface({
	discoveryPaths = t.array(t.string),
	rememberLastOpenedStory = t.boolean,
	colorMode = t.string,
	themeName = t.string,
	sidebarWidth = t.number,
	controlsHeight = t.number,
})

-- Settings saved by older versions of Flipbook store the color mode as `theme`.
local function migrate(saved: { [string]: unknown }): { [string]: unknown }
	if saved.theme ~= nil then
		return Sift.Dictionary.join(saved, {
			colorMode = if saved.colorMode ~= nil then saved.colorMode else saved.theme,
			theme = Sift.None,
		})
	end
	return saved
end

-- defaultValue needs to be kept in sync with the keys in defaultSettings
for key in defaultSettings do
	assert(defaultValue[key] ~= nil, "setting with key {key} is missing from UserSettingsStore")
end

-- Initialize the store eagerly at module level so createPluginSettingsStore's
-- internal Charm.effect is a top-level effect, not one nested inside a computed.
local get = Charm.signal(FlipbookStorage.createPluginSettingsStore({
	storageKey = "FlipbookUserSettings",
	defaultValue = defaultValue,
	validate = validate,
	migrate = migrate,
	getPlugin = function()
		return PluginStore.get().getPlugin()
	end,
	log = logCallbacks,
}))

return {
	get = get,
	migrate = migrate,
}

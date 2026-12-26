local Charm = require("@pkg/Charm")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Sift = require("@pkg/Sift")
local t = require("@pkg/t")

local PluginStore = require("@root/Plugin/PluginStore")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local logCallbacks = require("@root/Common/logCallbacks")

export type UserSettings = {
	discoveryPaths: defaultSettings.PathListValue,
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
	discoveryPaths = t.strictInterface({
		disabledDefaults = t.array(t.string),
		customPaths = t.array(t.strictInterface({
			path = t.string,
			enabled = t.boolean,
		})),
	}),
	rememberLastOpenedStory = t.boolean,
	colorMode = t.string,
	themeName = t.string,
	sidebarWidth = t.number,
	controlsHeight = t.number,
})

local function migrateDiscoveryPaths(raw: unknown): defaultSettings.PathListValue?
	if typeof(raw) ~= "table" then
		return nil
	end
	if (raw :: { [unknown]: unknown }).disabledDefaults ~= nil then
		return nil
	end

	local pathList: { string } = {}
	for index, entry in raw :: { [unknown]: unknown } do
		if typeof(index) ~= "number" or typeof(entry) ~= "string" then
			return nil
		end
		pathList[index] = entry
	end

	local defaultPaths = defaultSettings.discoveryPaths.defaultPaths
	local disabledDefaults: { string } = {}
	for _, defaultPath in defaultPaths do
		if table.find(pathList, defaultPath) == nil then
			table.insert(disabledDefaults, defaultPath)
		end
	end

	local customPaths: { defaultSettings.CustomDiscoveryPath } = {}
	for _, path in pathList do
		if table.find(defaultPaths, path) == nil then
			table.insert(customPaths, {
				path = path,
				enabled = true,
			})
		end
	end

	return {
		disabledDefaults = disabledDefaults,
		customPaths = customPaths,
	}
end

-- Settings saved by older versions of Flipbook store the color mode as `theme`.
local function migrate(saved: { [string]: unknown }): { [string]: unknown }
	local nextSaved = saved
	if nextSaved.theme ~= nil then
		nextSaved = Sift.Dictionary.join(nextSaved, {
			colorMode = if nextSaved.colorMode ~= nil then nextSaved.colorMode else nextSaved.theme,
			theme = Sift.None,
		})
	end

	local migratedDiscoveryPaths = migrateDiscoveryPaths(nextSaved.discoveryPaths)
	if migratedDiscoveryPaths ~= nil then
		nextSaved = Sift.Dictionary.join(nextSaved, {
			discoveryPaths = migratedDiscoveryPaths,
		})
	end

	return nextSaved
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

local HttpService = game:GetService("HttpService")

local Charm = require("@pkg/Charm")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Sift = require("@pkg/Sift")

local types = require("@root/types")

type Pluginlike = FlipbookRuntime.Pluginlike
type PluginSettingsStore<T> = types.PluginSettingsStore<T>
type PluginSettingsStoreOptions<T> = types.PluginSettingsStoreOptions<T>
type Update<T> = types.Update<T>

--[[
	Creates a store to manage plugin settings.

	Settings are persisted using Plugin:SetSetting and Plugin:GetSetting, and are
	stored as JSON strings. The settings are loaded once when the plugin signal
	first yields a plugin, and any changes to the settings are automatically
	saved.

	`migrate` receives the decoded settings before defaults are filled in and
	validation runs, so renamed keys can be carried over.
]]
local function createPluginSettingsStore<T>(options: PluginSettingsStoreOptions<T>): PluginSettingsStore<T>
	local getStorage, setStorageSignal = Charm.signal(options.defaultValue)
	local getIsLoading, setIsLoading = Charm.signal(true)
	local getErr, setErr = Charm.signal<<string?>>(nil)
	local getIsInitialized, setIsInitialized = Charm.signal(false)
	local prevStorage: T?

	local function logDebug(message: string)
		if options.log and options.log.debug then
			options.log.debug(message)
		end
	end

	local function logInfo(message: string, detail: unknown?)
		if options.log and options.log.info then
			options.log.info(message, detail)
		end
	end

	local function logWarn(message: string, detail: unknown?)
		if options.log and options.log.warn then
			options.log.warn(message, detail)
		end
	end

	local function readPluginSettingsAsync(plugin: Pluginlike): T?
		logInfo(`reading plugin settings for {options.storageKey} from disk...`)

		local data: unknown
		local success, err = pcall(function()
			data = plugin:GetSetting(options.storageKey)
		end)

		if success then
			logInfo(`read raw plugin settings for {options.storageKey}:`, data)
		else
			logWarn(`failed to read plugin settings for {options.storageKey}: {err}`)
			setErr(err)
			return nil
		end

		if typeof(data) == "string" then
			logInfo(`deserializing plugin settings for {options.storageKey} to object...`)

			local json: unknown
			success, err = pcall(function()
				json = HttpService:JSONDecode(data)
			end)

			if not success then
				logWarn(`failed to load plugin settings for {options.storageKey}: {err}`)
				setErr(err)
				return nil
			end

			if options.migrate and typeof(json) == "table" then
				json = options.migrate(json :: { [string]: unknown })
			end

			-- Saved settings lack any keys added to the defaults since they were
			-- written, so fill those in before validating.
			if typeof(json) == "table" and typeof(options.defaultValue) == "table" then
				json = Sift.Dictionary.join(options.defaultValue, json)
			end

			success, err = options.validate(json)

			if not success then
				logWarn(`plugin settings are malformed for {options.storageKey}: {err}`)
				setErr(err)
				return nil
			end

			logInfo(`got plugin settings for {options.storageKey}:`, json)

			return json :: T
		end

		logInfo("no plugin settings to read")

		return nil
	end

	local function writePluginSettingsAsync(plugin: Pluginlike, storage: T)
		logInfo("writing plugin settings to disk...")
		local data: string?
		local success, err = pcall(function()
			data = HttpService:JSONEncode(storage)
		end)

		if success then
			logInfo(`parsed storage value into JSON: {data}`)
		else
			logWarn(`failed to parse storage value into JSON: {err}`)
			setErr(err)
			return
		end

		if data then
			success, err = pcall(function()
				plugin:SetSetting(options.storageKey, data)
			end)

			if success then
				logInfo(`wrote plugin settings to disk: {data}`)
			else
				logWarn(`failed to write plugin settings to disk: {err}`)
			end
		end
	end

	local function setStorageInternal(newValue: Update<T>): T
		setStorageSignal(newValue)

		local newStorage = Charm.untracked(getStorage)

		if newStorage ~= prevStorage then
			local plugin = Charm.untracked(options.getPlugin)

			if plugin then
				task.spawn(function()
					writePluginSettingsAsync(plugin, newStorage)
				end)
			end
		else
			logDebug("skipping disk write since storage value did not change")
		end

		prevStorage = newStorage

		return newStorage
	end

	local function setStorage(newValue: Update<T>): T
		assert(
			not Charm.untracked(getIsLoading),
			"attempt to set storage while PluginSettingsStore is still loading. Call `PluginSettingsStore.waitForLoaded()` before setting storage"
		)

		return setStorageInternal(newValue)
	end

	local function waitForLoaded()
		while getIsLoading() do
			task.wait()
		end
	end

	local function loadInitialSettings(plugin: Pluginlike)
		if not getIsLoading() then
			logWarn("attempt to load initial plugin settings after loading has already finished")
			return
		end

		if getIsInitialized() then
			logWarn("attempt to load initial settings after they've already been initialized")
			return
		end

		logDebug("loading initial plugin settings")

		task.spawn(function()
			local data = readPluginSettingsAsync(plugin)

			if data then
				setStorageInternal(data)
				logDebug("finished loading plugin settings")
			else
				logDebug("no data on disk")
			end

			setIsLoading(false)
			setIsInitialized(true)
		end)
	end

	local function isSettingDefault(settingName: string): boolean
		local storage = Charm.untracked(getStorage)
		if typeof(options.defaultValue) ~= "table" or typeof(storage) ~= "table" then
			return true
		end

		local settingDefaultValue = options.defaultValue[settingName]
		local storedValue = storage[settingName]

		if storedValue == nil then
			return true
		end

		if typeof(storedValue) == "table" and typeof(settingDefaultValue) == "table" then
			return Sift.Dictionary.equalsDeep(
				storedValue :: { [unknown]: unknown },
				settingDefaultValue :: { [unknown]: unknown }
			)
		end

		return storedValue == settingDefaultValue
	end

	Charm.effect(function()
		local plugin = options.getPlugin()

		if plugin and not getIsInitialized() then
			loadInitialSettings(plugin)
		end
	end)

	return {
		getIsLoading = getIsLoading,
		getErr = getErr,
		getStorage = getStorage,
		setStorage = setStorage,
		isSettingDefault = isSettingDefault,
		waitForLoaded = waitForLoaded,
	}
end

return createPluginSettingsStore

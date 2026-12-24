local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Telemetry = require("@workspace/flipbook-telemetry/src")

local requestAsync = require("@root/requestAsync")
local types = require("@root/types")

type AppMode = FlipbookRuntime.AppMode
type ConsentState = Telemetry.ConsentState
type CreateTelemetryOptions = types.CreateTelemetryOptions
type Pluginlike = FlipbookRuntime.Pluginlike
type RequestFn = types.RequestFn
type TelemetryClient = Telemetry.TelemetryClient
type TelemetryEnvelope = Telemetry.TelemetryEnvelope

local AppMode = FlipbookRuntime.AppMode
local getBuildInfo = FlipbookRuntime.getBuildInfo
local STORAGE_KEY = "FlipbookTelemetry"
local LEGACY_SETTINGS_KEY = "FlipbookUserSettings"

local function getLegacyConsent(plugin: Pluginlike): ConsentState?
	local success, value = pcall(function()
		return plugin:GetSetting(LEGACY_SETTINGS_KEY)
	end)
	if not success or typeof(value) ~= "string" then
		return nil
	end

	local decodedSuccess, decoded = pcall(function(): unknown
		return HttpService:JSONDecode(value)
	end)
	if not decodedSuccess or typeof(decoded) ~= "table" then
		return nil
	end

	local settings = decoded :: { [string]: unknown }
	if settings.collectAnonymousUsageData == false then
		return Telemetry.ConsentState.Denied
	end

	return nil
end

local function getTelemetrySource(mode: AppMode): Telemetry.TelemetrySource
	if mode == AppMode.EmbeddedClient then
		return Telemetry.TelemetrySource.EmbeddedClient
	end
	return Telemetry.TelemetrySource.PluginWidget
end

local function createTelemetry(mode: AppMode, plugin: Pluginlike, options: CreateTelemetryOptions?): TelemetryClient
	local isEmbedded = mode == AppMode.EmbeddedClient
	local buildInfo = getBuildInfo()
	local log = if options then options.log else nil
	local sendRequest: RequestFn = if options and options.request then options.request else requestAsync

	return Telemetry.create({
		context = {
			buildChannel = buildInfo.channel,
			buildHash = buildInfo.hash,
			buildVersion = buildInfo.version,
			source = getTelemetrySource(mode),
			isStudio = RunService:IsStudio(),
		},
		disabled = isEmbedded,
		readLegacyConsent = function()
			return getLegacyConsent(plugin)
		end,
		storage = if isEmbedded
			then nil
			else {
				read = function()
					return plugin:GetSetting(STORAGE_KEY)
				end,
				write = function(value: string)
					plugin:SetSetting(STORAGE_KEY, value)
				end,
			},
		transport = function(envelope: TelemetryEnvelope)
			if log and log.info then
				log.info(`firing event {envelope.eventName}`)
			end
			sendRequest(`{_G.BASE_URL}/telemetry`, {
				method = "POST",
				body = envelope,
				log = log,
			})
		end,
		warn = function(message: string)
			if log and log.warn then
				log.warn(message)
			end
		end,
	})
end

return createTelemetry

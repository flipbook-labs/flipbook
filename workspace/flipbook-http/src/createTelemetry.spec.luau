local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local Telemetry = require("@workspace/flipbook-telemetry/src")

local createTelemetry = require("./createTelemetry")

local AppMode = FlipbookRuntime.AppMode
local expect = JestGlobals.expect
local test = JestGlobals.test

type Pluginlike = FlipbookRuntime.Pluginlike

local function createStubPlugin(): Pluginlike
	local settings: { [string]: unknown } = {}

	return {
		GetSetting = function(_self: Pluginlike, key: string): unknown
			return settings[key]
		end,
		SetSetting = function(_self: Pluginlike, key: string, value: unknown)
			settings[key] = value
		end,
		GetMouse = function(): PluginMouse
			-- lute-lint-ignore(no_any)
			return {
				Icon = "",
			} :: any
		end,
		OpenScript = function() end,
	}
end

local function createPluginWithLegacySettings(settings: unknown): Pluginlike
	local plugin = createStubPlugin()
	plugin:SetSetting("FlipbookUserSettings", HttpService:JSONEncode(settings))
	return plugin
end

test("restores an opt-out saved by the old settings", function()
	local plugin = createPluginWithLegacySettings({
		collectAnonymousUsageData = false,
	})

	local telemetry = createTelemetry(AppMode.PluginWidget, plugin, {
		request = function()
			return nil
		end,
	})
	telemetry.waitForLoaded()

	expect(telemetry.getConsent()).toBe(Telemetry.ConsentState.Denied)
	expect(telemetry.capture({ eventName = "AppOpened" })).toBe(false)

	local stored = HttpService:JSONDecode(plugin:GetSetting("FlipbookTelemetry") :: string)
	expect(stored.consent).toBe(Telemetry.ConsentState.Denied)
end)

test("asks again when the old settings allowed collection", function()
	local plugin = createPluginWithLegacySettings({
		collectAnonymousUsageData = true,
	})

	local telemetry = createTelemetry(AppMode.PluginWidget, plugin, {
		request = function()
			return nil
		end,
	})
	telemetry.waitForLoaded()

	expect(telemetry.getConsent()).toBe(Telemetry.ConsentState.Unknown)
	expect(plugin:GetSetting("FlipbookTelemetry")).toBeNil()
end)

test("asks when the old settings can't be read", function()
	local plugin = createStubPlugin()
	plugin:SetSetting("FlipbookUserSettings", "not json")

	local telemetry = createTelemetry(AppMode.PluginWidget, plugin, {
		request = function()
			return nil
		end,
	})
	telemetry.waitForLoaded()

	expect(telemetry.getConsent()).toBe(Telemetry.ConsentState.Unknown)
end)

test("prefers a saved decision over the old settings", function()
	local plugin = createPluginWithLegacySettings({
		collectAnonymousUsageData = false,
	})

	local first = createTelemetry(AppMode.PluginWidget, plugin, {
		request = function()
			return nil
		end,
	})
	first.waitForLoaded()
	expect(first.setConsent(Telemetry.ConsentState.Granted)).toBe(true)

	local second = createTelemetry(AppMode.PluginWidget, plugin, {
		request = function()
			return nil
		end,
	})
	second.waitForLoaded()

	expect(second.getConsent()).toBe(Telemetry.ConsentState.Granted)
end)

test("posts captured events to the telemetry endpoint when consent is granted", function()
	local plugin = createStubPlugin()
	local sentUrls: { string } = {}
	local sentEnvelopes: { Telemetry.TelemetryEnvelope } = {}

	local telemetry = createTelemetry(AppMode.PluginWidget, plugin, {
		request = function(url, options)
			table.insert(sentUrls, url)
			if options and options.body then
				table.insert(sentEnvelopes, options.body :: Telemetry.TelemetryEnvelope)
			end
			return nil
		end,
	})
	telemetry.waitForLoaded()
	telemetry.setConsent(Telemetry.ConsentState.Granted)
	telemetry.capture({ eventName = "AppOpened" })
	task.wait()

	expect(sentUrls[1]).toMatch("/telemetry$")
	expect(#sentEnvelopes).toBe(1)
	expect(sentEnvelopes[1].eventName).toBe("AppOpened")
	expect(sentEnvelopes[1].source).toBe(Telemetry.TelemetrySource.PluginWidget)
	expect(sentEnvelopes[1].isStudio).toBe(RunService:IsStudio())
end)

test("disables collection in embedded mode", function()
	local plugin = createStubPlugin()
	local sentCount = 0

	local telemetry = createTelemetry(AppMode.EmbeddedClient, plugin, {
		request = function()
			sentCount += 1
			return nil
		end,
	})

	expect(telemetry.setConsent(Telemetry.ConsentState.Granted)).toBe(false)
	expect(telemetry.capture({ eventName = "AppOpened" })).toBe(false)
	expect(sentCount).toBe(0)
end)

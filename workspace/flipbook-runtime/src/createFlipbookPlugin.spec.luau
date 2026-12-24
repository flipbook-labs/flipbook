local HttpService = game:GetService("HttpService")

local JestGlobals = require("@pkg/JestGlobals")
local Telemetry = require("@workspace/flipbook-telemetry/src")

local AppMode = require("@root/AppMode")
local defaultPlugin = require("@root/defaultPlugin")
local types = require("@root/types")

local ConsentState = Telemetry.ConsentState
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

type AppHandle = types.AppHandle
type AppMountOptions = types.AppMountOptions

-- Required in beforeEach, after FlipbookAgents is mocked.
local createFlipbookPlugin: typeof(require("./createFlipbookPlugin"))

local widget: DockWidgetPluginGui
local host: AppHandle?
local mountCount: number
local unmountCount: number
local gatewayCleanupCount: number
local receivedOptions: AppMountOptions?

beforeEach(function()
	mountCount = 0
	unmountCount = 0
	gatewayCleanupCount = 0
	receivedOptions = nil
	host = nil

	-- The agent gateway publishes under CoreGui, which specs can't access.
	jest.mock(script.Parent.Parent["flipbook-agents"], function()
		return {
			createAgentController = function()
				return {}
			end,
			createAgentGateway = function()
				return function()
					gatewayCleanupCount += 1
				end
			end,
		}
	end)

	createFlipbookPlugin = require("./createFlipbookPlugin")

	-- Only Studio can create a DockWidgetPluginGui. A ScreenGui has the same
	-- Enabled property.
	widget = (Instance.new("ScreenGui") :: Instance) :: DockWidgetPluginGui
	widget.Enabled = false
end)

afterEach(function()
	if host then
		host.destroy()
		host = nil
	end
	widget:Destroy()
end)

local function createStubApp(_container: GuiBase2d, options: AppMountOptions?): AppHandle
	receivedOptions = options
	return {
		mount = function()
			mountCount += 1
		end,
		unmount = function()
			unmountCount += 1
		end,
		destroy = function()
			unmountCount += 1
		end,
	}
end

local function createTelemetryClient(isGranted: boolean?)
	local sentEvents: { string } = {}
	local client = Telemetry.create({
		context = {
			buildChannel = "test",
			buildHash = "test",
			buildVersion = "0.0.0",
		},
		transport = function(envelope)
			table.insert(sentEvents, envelope.eventName)
		end,
	})
	if isGranted ~= false then
		client.setConsent(ConsentState.Granted)
	end
	return client, sentEvents
end

test("mounts eagerly with PluginWidget options and disables app-managed lifecycle telemetry", function()
	local telemetry = createTelemetryClient()

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	expect(mountCount).toBe(1)
	assert(receivedOptions, "expected createApp to receive options")
	expect(receivedOptions.mode).toBe(AppMode.PluginWidget)
	expect(receivedOptions.plugin).toBe(defaultPlugin)
	expect(receivedOptions.overlayGui).toBe(widget)
	expect(receivedOptions.telemetry).toBe(telemetry)
	expect(receivedOptions.trackLifecycleTelemetry).toBe(false)
end)

test("fires AppOpened and AppClosed as widget visibility changes", function()
	local telemetry, sentEvents = createTelemetryClient()

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	expect(sentEvents).toEqual({})

	widget.Enabled = true
	task.wait()
	widget.Enabled = false
	task.wait()

	expect(sentEvents).toEqual({ "AppOpened", "AppClosed" })
end)

test("fires AppOpened immediately when the widget starts enabled and AppClosed on destroy", function()
	widget.Enabled = true
	local telemetry, sentEvents = createTelemetryClient()

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	expect(sentEvents).toEqual({ "AppOpened" })

	assert(host, "expected host")
	host.destroy()
	host = nil

	expect(sentEvents).toEqual({ "AppOpened", "AppClosed" })
	expect(unmountCount).toBe(1)
	expect(gatewayCleanupCount).toBe(1)
end)

test("fires AppOpened once consent is granted while the widget is already visible", function()
	widget.Enabled = true
	local telemetry, sentEvents = createTelemetryClient(false)

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	expect(sentEvents).toEqual({})

	telemetry.setConsent(ConsentState.Granted)
	task.wait()

	expect(sentEvents).toEqual({ "AppOpened" })

	widget.Enabled = false
	task.wait()

	expect(sentEvents).toEqual({ "AppOpened", "AppClosed" })
end)

test("fires AppOpened when persisted consent finishes loading while the widget is visible", function()
	widget.Enabled = true
	local sentEvents: { string } = {}
	local pendingRead: thread? = nil
	local persistedConsent = HttpService:JSONEncode({
		version = 2,
		consent = ConsentState.Granted,
		anonymousId = "persisted-id",
	})
	local telemetry = Telemetry.create({
		context = {
			buildChannel = "test",
			buildHash = "test",
			buildVersion = "0.0.0",
		},
		storage = {
			read = function()
				pendingRead = coroutine.running()
				return coroutine.yield()
			end,
			write = function() end,
		},
		transport = function(envelope)
			table.insert(sentEvents, envelope.eventName)
		end,
	})

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	expect(telemetry.getIsLoading()).toBe(true)
	expect(sentEvents).toEqual({})

	assert(pendingRead, "expected consent storage read to start")
	task.spawn(pendingRead, persistedConsent)
	telemetry.waitForLoaded()
	task.wait()

	expect(telemetry.getConsent()).toBe(ConsentState.Granted)
	expect(sentEvents).toEqual({ "AppOpened" })
end)

test("does not fire AppOpened when consent is granted while the widget is hidden", function()
	widget.Enabled = false
	local telemetry, sentEvents = createTelemetryClient(false)

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	telemetry.setConsent(ConsentState.Granted)
	task.wait()

	expect(telemetry.getConsent()).toBe(ConsentState.Granted)
	expect(sentEvents).toEqual({})

	widget.Enabled = true
	task.wait()

	expect(sentEvents).toEqual({ "AppOpened" })
end)

test("does not double-fire AppOpened when consent is revoked and granted again in one open session", function()
	widget.Enabled = true
	local telemetry, sentEvents = createTelemetryClient(true)

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})
	task.wait()

	expect(sentEvents).toEqual({ "AppOpened" })

	telemetry.setConsent(ConsentState.Denied)
	telemetry.setConsent(ConsentState.Granted)
	task.wait()

	expect(telemetry.getConsent()).toBe(ConsentState.Granted)
	expect(sentEvents).toEqual({ "AppOpened" })
end)

test("stops watching consent changes after destroy", function()
	widget.Enabled = true
	local telemetry, sentEvents = createTelemetryClient(false)

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	assert(host, "expected host")
	host.destroy()
	host = nil

	telemetry.setConsent(ConsentState.Granted)
	task.wait()

	expect(telemetry.getConsent()).toBe(ConsentState.Granted)
	expect(sentEvents).toEqual({})
end)

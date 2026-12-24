local JestGlobals = require("@pkg/JestGlobals")
local Telemetry = require("@workspace/flipbook-telemetry/src")

local AppMode = require("@root/AppMode")
local createPluginAppSurface = require("@root/createPluginAppSurface")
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
type PluginAppSurface = createPluginAppSurface.PluginAppSurface

-- Required in beforeEach, after FlipbookAgents is mocked.
local createFlipbookPlugin: typeof(require("./createFlipbookPlugin"))

local widget: DockWidgetPluginGui
local toolbarClick: BindableEvent
local host: AppHandle?
local mountCount: number
local unmountCount: number
local gatewayCleanupCount: number
local receivedContainer: GuiBase2d?
local receivedOptions: AppMountOptions?
local mockSurface: PluginAppSurface?

beforeEach(function()
	mountCount = 0
	unmountCount = 0
	gatewayCleanupCount = 0
	receivedContainer = nil
	receivedOptions = nil
	mockSurface = nil
	host = nil

	-- The agent gateway publishes under CoreGui, which specs can't access.
	jest.mock(script.Parent.Parent["flipbook-agents"], function()
		return {
			-- Keeps the surface so specs can move the app the way an agent would.
			createAgentController = function(_widget: DockWidgetPluginGui, surface: PluginAppSurface)
				mockSurface = surface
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

	-- Only Studio can create a PluginToolbarButton. The plugin only needs its
	-- Click signal and SetActive.
	toolbarClick = Instance.new("BindableEvent")
end)

afterEach(function()
	if host then
		host.destroy()
		host = nil
	end
	widget:Destroy()
	toolbarClick:Destroy()
end)

local function createStubApp(container: GuiBase2d, options: AppMountOptions?): AppHandle
	receivedContainer = container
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

local function createTelemetryClient()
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
	client.setConsent(ConsentState.Granted)
	return client, sentEvents
end

test("mounts eagerly with PluginWidget options and disables app-managed lifecycle telemetry", function()
	local telemetry = createTelemetryClient()

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
	})

	local surface = assert(mockSurface, "the plugin did not create a surface")
	expect(mountCount).toBe(1)
	expect(receivedContainer).toBe(surface.container)
	assert(receivedOptions, "expected createApp to receive options")
	expect(receivedOptions.mode).toBe(AppMode.PluginWidget)
	expect(receivedOptions.plugin).toBe(defaultPlugin)
	expect(receivedOptions.overlayGui).toBe(surface.container)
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

test("brings the app back from the viewport when the toolbar button is clicked", function()
	local telemetry, sentEvents = createTelemetryClient()
	local button = ({
		Click = toolbarClick.Event,
		SetActive = function() end,
	} :: unknown) :: PluginToolbarButton

	host = createFlipbookPlugin(defaultPlugin, widget, {
		createApp = createStubApp,
		telemetry = telemetry,
		button = button,
	})
	local surface = assert(mockSurface, "the plugin did not create a surface")

	surface.openViewport()
	task.wait()

	toolbarClick:Fire()
	task.wait()

	expect(surface.getName()).toBe("widget")
	expect(widget.Enabled).toBe(true)
	-- The app stays visible through the move, so it reports no close or reopen.
	expect(sentEvents).toEqual({ "AppOpened" })
end)

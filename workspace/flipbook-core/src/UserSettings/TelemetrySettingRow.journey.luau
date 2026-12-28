local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local createUITestHost = require("@root/Testing/createUITestHost")

local AppMode = FlipbookRuntime.AppMode
local ConsentState = Telemetry.ConsentState
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

type AppMode = FlipbookRuntime.AppMode
type Pluginlike = FlipbookRuntime.Pluginlike
type UITestHost = createUITestHost.UITestHost

-- Required in beforeEach, after requestAsync is mocked.
local ContextProviders: typeof(require("@root/Common/ContextProviders"))
local TelemetrySettingRow: typeof(require("./TelemetrySettingRow"))
local createFlipbookStore: typeof(require("@root/FlipbookStore/createFlipbookStore"))

local settings: { [string]: unknown }
local canSave: boolean
local plugin: Pluginlike
local host: UITestHost
local mockSentEvents: { string }

beforeEach(function()
	mockSentEvents = {}

	jest.mock(script.Parent.Parent.Parent["flipbook-http"].requestAsync, function()
		return function(_url: string, options: { body: { eventName: string } })
			table.insert(mockSentEvents, options.body.eventName)
			return nil
		end
	end)

	ContextProviders = require("@root/Common/ContextProviders")
	TelemetrySettingRow = require("./TelemetrySettingRow")
	createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")

	settings = {}
	canSave = true
	plugin = {
		GetMouse = function()
			return ({
				Icon = "",
			} :: unknown) :: PluginMouse
		end,
		GetSetting = function(_self, key: string)
			return settings[key]
		end,
		OpenScript = function() end,
		SetSetting = function(_self, key: string, value: unknown)
			if not canSave then
				error("the plugin can't save settings")
			end
			settings[key] = value
		end,
	} :: Pluginlike

	host = createUITestHost()
end)

afterEach(function()
	host.destroy()
end)

local function renderRow(mode: AppMode?)
	local appMode: AppMode = mode or AppMode.PluginWidget
	local store = createFlipbookStore({
		mode = appMode,
		plugin = plugin,
	})

	host.render(React.createElement(ContextProviders, {
		plugin = plugin,
		overlayGui = host.screenGui,
		mode = appMode,
		store = store,
	}, {
		Row = React.createElement(TelemetrySettingRow),
	}))

	return store.telemetry
end

local function findCheckboxLabel(): GuiObject?
	return host.findText("Help improve Flipbook by sending anonymous usage data")
end

local function findCheckboxControl(): GuiObject?
	local option = host.screenGui:FindFirstChild("Option", true)
	return if option and option:IsA("GuiObject") then option else nil
end

local function toggleCheckbox()
	local label = assert(findCheckboxLabel(), "TelemetrySettingRow checkbox not rendered")
	host.click(label)
end

test("starts unchecked when no choice is saved", function()
	local telemetry = renderRow()
	local control = assert(findCheckboxControl(), "expected checkbox control to render")

	expect(findCheckboxLabel()).never.toBeNil()
	expect(control.Active).toBe(true)
	expect(telemetry.getConsent()).toBe(ConsentState.Unknown)
end)

test("can't be changed while consent is loading", function()
	plugin.GetSetting = function()
		return coroutine.yield()
	end

	local telemetry = renderRow()

	local control = assert(findCheckboxControl(), "expected checkbox control to render")
	local label = assert(findCheckboxLabel(), "expected checkbox to render")

	expect(control.Active).toBe(false)

	host.click(label)
	expect(telemetry.getConsent()).toBe(ConsentState.Unknown)
	expect(mockSentEvents).toEqual({})
end)

test("shares usage data when checked", function()
	local telemetry = renderRow()

	toggleCheckbox()

	expect(telemetry.getConsent()).toBe(ConsentState.Granted)
	expect(mockSentEvents).toEqual({ "TelemetryOptedIn" })
end)

test("stops sharing usage data when unchecked", function()
	local telemetry = renderRow()
	toggleCheckbox()

	toggleCheckbox()

	expect(telemetry.getConsent()).toBe(ConsentState.Denied)
	expect(mockSentEvents).toEqual({ "TelemetryOptedIn" })
	expect(telemetry.capture({ eventName = "AppOpened" })).toBe(false)
end)

test("stays unchecked when sharing can't be saved", function()
	local telemetry = renderRow()

	canSave = false
	toggleCheckbox()

	expect(telemetry.getConsent()).toBe(ConsentState.Unknown)
	expect(mockSentEvents).toEqual({})
end)

test("doesn't appear in embedded clients", function()
	renderRow(AppMode.EmbeddedClient)

	expect(findCheckboxLabel()).toBeNil()
end)

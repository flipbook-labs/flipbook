local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])

local createFoundationStub = require("@root/Testing/createFoundationStub")

local AppMode = FlipbookRuntime.AppMode
local ConsentState = Telemetry.ConsentState
local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

type AppMode = FlipbookRuntime.AppMode
type Pluginlike = FlipbookRuntime.Pluginlike

local ALLOW_LABEL = "Share usage data"
local DECLINE_LABEL = "No thanks"
local SAVE_ERROR = "Flipbook couldn't save your choice. Try again."

-- Required in beforeEach, after requestAsync and Foundation are mocked.
local FlipbookStoreContext: typeof(require("@root/FlipbookStore/FlipbookStoreContext"))
local TelemetryConsentBanner: typeof(require("./TelemetryConsentBanner"))
local createFlipbookStore: typeof(require("@root/FlipbookStore/createFlipbookStore"))

local foundation = createFoundationStub()
local settings: { [string]: unknown }
local canSave: boolean
local plugin: Pluginlike
local root: ReactRoblox.RootType
local mockSentEvents: { string }

beforeEach(function()
	mockSentEvents = {}

	jest.mock(script.Parent.Parent.Parent["flipbook-http"].requestAsync, function()
		return function(_url: string, options: { body: { eventName: string } })
			table.insert(mockSentEvents, options.body.eventName)
			return nil
		end
	end)

	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)

	FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
	TelemetryConsentBanner = require("./TelemetryConsentBanner")
	createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")

	settings = {}
	canSave = true
	plugin = {
		GetSetting = function(_self, key: string)
			return settings[key]
		end,
		SetSetting = function(_self, key: string, value: unknown)
			if not canSave then
				error("the plugin can't save settings")
			end
			settings[key] = value
		end,
	} :: Pluginlike

	root = ReactRoblox.createRoot(Instance.new("Folder"))
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
end)

local function renderBanner(mode: AppMode?)
	local store = createFlipbookStore({
		mode = mode or AppMode.PluginWidget,
		plugin = plugin,
	})

	act(function()
		root:render(React.createElement(FlipbookStoreContext.Provider, {
			store = store,
		}, {
			Banner = React.createElement(TelemetryConsentBanner),
		}))
	end)

	return store.telemetry
end

local function isBannerShown(): boolean
	return #foundation.getMountedProps("Button") > 0
end

local function isSaveErrorShown(): boolean
	for _, props in foundation.getMountedProps("Text") do
		if props.Text == SAVE_ERROR then
			return true
		end
	end
	return false
end

local function pressButton(label: string)
	for _, props in foundation.getMountedProps("Button") do
		if props.text == label then
			act(function()
				props.onActivated()
			end)
			return
		end
	end
	error(`Button "{label}" is not mounted`)
end

test("shows a non-blocking banner without a modal dialog when no choice is saved", function()
	local telemetry = renderBanner()

	expect(isBannerShown()).toBe(true)
	expect(#foundation.getMountedProps("Dialog.Root")).toBe(0)
	expect(telemetry.getConsent()).toBe(ConsentState.Unknown)
	expect(mockSentEvents).toEqual({})
end)

test("waits for consent to load before showing the banner", function()
	local loading: thread?
	plugin.GetSetting = function()
		loading = coroutine.running()
		return coroutine.yield()
	end

	renderBanner()
	expect(isBannerShown()).toBe(false)

	plugin.GetSetting = function()
		return nil
	end
	act(function()
		assert(loading, "consent did not start loading")
		task.spawn(loading, nil)
	end)
	expect(isBannerShown()).toBe(true)
end)

test("shares usage data once the user explicitly opts in", function()
	local telemetry = renderBanner()

	pressButton(ALLOW_LABEL)

	expect(telemetry.getConsent()).toBe(ConsentState.Granted)
	expect(mockSentEvents).toEqual({ "TelemetryOptedIn" })
	expect(isBannerShown()).toBe(false)
end)

test("declines without sending events when the user chooses No thanks", function()
	local telemetry = renderBanner()

	pressButton(DECLINE_LABEL)

	expect(telemetry.getConsent()).toBe(ConsentState.Denied)
	expect(mockSentEvents).toEqual({})
	expect(isBannerShown()).toBe(false)
end)

test("doesn't ask again after a choice is saved", function()
	renderBanner()
	pressButton(DECLINE_LABEL)
	act(function()
		root:unmount()
	end)

	root = ReactRoblox.createRoot(Instance.new("Folder"))
	local telemetry = renderBanner()

	expect(telemetry.getConsent()).toBe(ConsentState.Denied)
	expect(isBannerShown()).toBe(false)
end)

test("doesn't ask in embedded clients", function()
	renderBanner(AppMode.EmbeddedClient)

	expect(isBannerShown()).toBe(false)
end)

type SaveFailureCase = {
	label: string,
	expectedConsent: Telemetry.ConsentState,
	expectedEvents: { string },
}

local SAVE_FAILURE_CASES: { SaveFailureCase } = {
	{
		label = ALLOW_LABEL,
		expectedConsent = ConsentState.Granted,
		expectedEvents = { "TelemetryOptedIn" },
	},
	{
		label = DECLINE_LABEL,
		expectedConsent = ConsentState.Denied,
		expectedEvents = {},
	},
}

for _, case in SAVE_FAILURE_CASES do
	test(`stays visible with an error when saving fails after pressing {case.label}`, function()
		local telemetry = renderBanner()

		canSave = false
		pressButton(case.label)

		expect(isBannerShown()).toBe(true)
		expect(isSaveErrorShown()).toBe(true)
		expect(telemetry.getConsent()).never.toBe(ConsentState.Granted)
		expect(mockSentEvents).toEqual({})

		canSave = true
		pressButton(case.label)

		expect(isBannerShown()).toBe(false)
		expect(telemetry.getConsent()).toBe(case.expectedConsent)
		expect(mockSentEvents).toEqual(case.expectedEvents)
	end)
end

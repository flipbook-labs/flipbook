local JestGlobals = require("@pkg/JestGlobals")
local ReactRoblox = require("@pkg/ReactRoblox")

local CommonTypes = require("@root/Common/types")
local createUITestHost = require("@root/Testing/createUITestHost")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

type Pluginlike = CommonTypes.Pluginlike
type UITestHost = createUITestHost.UITestHost

-- Required in beforeEach, after it mocks the modules the app depends on.
local createFlipbookApp: typeof(require("./createFlipbookApp"))

local host: UITestHost
local shouldAppThrow: boolean

beforeEach(function()
	shouldAppThrow = false

	jest.mock(script.Parent.Http.requestAsync, function()
		return function()
			return nil
		end
	end)

	-- Stands in for Flipbook's UI, and throws while `shouldAppThrow` is set.
	jest.mock(script.Parent.FlipbookApp, function()
		local React = require("@pkg/React")

		return function()
			if shouldAppThrow then
				error("app failed")
			end
			return React.createElement("Frame", {
				Name = "App",
			})
		end
	end)

	createFlipbookApp = require("./createFlipbookApp")

	host = createUITestHost()
end)

afterEach(function()
	host.destroy()
end)

local function createPlugin(): Pluginlike
	local settings: { [string]: unknown } = {}
	return {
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
			settings[key] = value
		end,
	} :: Pluginlike
end

test("shows a way to reload when an error escapes the app, and reloads it", function()
	shouldAppThrow = true
	local app = createFlipbookApp(host.container, {
		plugin = createPlugin(),
		overlayGui = host.screenGui,
		trackLifecycleTelemetry = false,
	})

	act(function()
		app.mount()
	end)

	expect(host.container:FindFirstChild("App", true)).toBeUndefined()
	expect(host.hasText("Flipbook ran into a problem")).toBe(true)
	expect(host.hasText("app failed")).toBe(true)

	local reloadButton = host.findButton("Reload Flipbook")
	assert(reloadButton, 'expected a "Reload Flipbook" button')

	shouldAppThrow = false
	host.click(reloadButton)

	expect(host.container:FindFirstChild("App", true)).toBeDefined()
	expect(host.hasText("Flipbook ran into a problem")).toBe(false)

	act(function()
		app.destroy()
	end)
end)

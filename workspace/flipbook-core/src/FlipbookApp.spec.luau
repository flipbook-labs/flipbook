local CoreGui = game:GetService("CoreGui")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local FlipbookApp = require("./FlipbookApp")

type Pluginlike = FlipbookRuntime.Pluginlike

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local jest = JestGlobals.jest
local expect = JestGlobals.expect
local test = JestGlobals.test

local container: Folder
local mockSettings: { [string]: unknown }
local mockPlugin: Pluginlike

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = CoreGui

	mockSettings = {}

	mockPlugin = {
		GetSetting = jest.fn(function(_self, key: string)
			task.wait() -- Simulate reading from disk
			return mockSettings[key]
		end),
		SetSetting = jest.fn(function(_self, key: string, value: unknown)
			task.wait() -- Simulate writing to disk
			mockSettings[key] = value
		end),
	} :: Pluginlike
end)

afterEach(function()
	container:Destroy()
end)

test("app smoketest", function()
	local root = ReactRoblox.createRoot(container)
	local app = React.createElement(ContextProviders, {
		plugin = mockPlugin,
	}, {
		FlipbookApp = React.createElement(FlipbookApp),
	})

	expect(function()
		root:render(app)
	end).never.toThrow()
end)

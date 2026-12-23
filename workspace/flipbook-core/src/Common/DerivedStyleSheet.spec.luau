local CoreGui = game:GetService("CoreGui")

local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local DerivedStyleSheet = require("@root/Common/DerivedStyleSheet")
local MockPlugin = require("@root/Testing/MockPlugin")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = CoreGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

test("derives from Foundation's active StyleSheet and links rules to its host", function()
	local foundationSheet: StyleSheet? = nil

	local function Harness()
		foundationSheet = Foundation.Hooks.useStyleSheet()

		return React.createElement("Frame", {
			Name = "Host",
		}, {
			Derived = React.createElement(DerivedStyleSheet, {
				rules = {
					HoverFrame = {
						selector = ".example:Hover",
						priority = 10,
						properties = {
							BackgroundTransparency = 0.5,
						},
					},
				},
			}),
		})
	end

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Harness = React.createElement(Harness),
		}))
	end)

	local host = container:FindFirstChild("Host", true)
	assert(host ~= nil, "expected Host Frame to render")

	local sheet = host:FindFirstChildOfClass("StyleSheet")
	local link = host:FindFirstChildOfClass("StyleLink")
	assert(sheet ~= nil, "expected DerivedStyleSheet to mount a StyleSheet")
	assert(link ~= nil, "expected DerivedStyleSheet to mount a StyleLink")
	expect(link.StyleSheet).toBe(sheet)
	expect(foundationSheet).toBeDefined()
	expect(sheet:GetDerives()).toEqual({ foundationSheet })

	local rule = sheet:FindFirstChild("HoverFrame")
	assert(rule and rule:IsA("StyleRule"), "expected HoverFrame StyleRule")
	expect(rule.Selector).toBe(".example:Hover")
	expect(rule.SelectorError).toBe("")
	expect(rule.Priority).toBe(10)
	expect(rule:GetProperty("BackgroundTransparency")).toBe(0.5)
end)

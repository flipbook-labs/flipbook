local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local InstancePicker = require("@root/Common/InstancePicker")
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

test("styles hover and press stroke thickness through a derived StyleSheet", function()
	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Picker = React.createElement(InstancePicker, {
				value = nil,
				onChanged = function() end,
			}),
		}))
	end)

	local picker: GuiObject? = nil
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("GuiObject") and descendant:HasTag("flipbook-instance-picker") then
			picker = descendant
			break
		end
	end

	assert(picker ~= nil, "expected InstancePicker tagged with flipbook-instance-picker")

	local sheet = picker:FindFirstChildOfClass("StyleSheet")
	local link = picker:FindFirstChildOfClass("StyleLink")
	assert(sheet ~= nil, "expected InstancePicker StyleSheet")
	assert(link ~= nil, "expected InstancePicker StyleLink")
	expect(link.StyleSheet).toBe(sheet)

	local rule = sheet:FindFirstChild("HoverOrPressStroke")
	assert(rule and rule:IsA("StyleRule"), "expected HoverOrPressStroke StyleRule")
	expect(rule.SelectorError).toBe("")
	expect(rule.Selector).toContain(":Hover::UIStroke")
	expect(rule.Selector).toContain(":Press::UIStroke")
	expect(rule:GetProperty("Thickness")).toBeGreaterThan(1)
end)

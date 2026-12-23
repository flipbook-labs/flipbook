local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local InstancePicker = require("./InstancePicker")
local MockPlugin = require("@root/Testing/MockPlugin")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local MOCK_CLASS_ICON: InstancePicker.ClassIcon = {
	Image = "rbxasset://textures/ClassImages.png",
	ImageRectOffset = Vector2.new(16, 0),
	ImageRectSize = Vector2.new(16, 16),
}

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

local function findClassIcon(): ImageLabel?
	local icon = container:FindFirstChild("ClassIcon", true)
	if icon and icon:IsA("ImageLabel") then
		return icon
	end
	return nil
end

local function findDisplayName(): TextLabel?
	local label = container:FindFirstChild("DisplayName", true)
	if label and label:IsA("TextLabel") then
		return label
	end
	return nil
end

test("renders the Explorer class icon beside the selected instance", function()
	local requestedClasses: { string } = {}
	local target: Instance = Instance.new("Folder")
	target.Name = "Stories"

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Picker = React.createElement(InstancePicker, {
				value = target,
				onChanged = function() end,
				getClassIcon = function(className)
					table.insert(requestedClasses, className)
					return MOCK_CLASS_ICON
				end,
			}),
		}))
	end)

	expect(requestedClasses).toContain("Folder")

	local icon = findClassIcon()
	assert(icon ~= nil, "expected ClassIcon ImageLabel to render")
	expect(icon.Image).toBe(MOCK_CLASS_ICON.Image)
	expect(icon.ImageRectOffset).toBe(MOCK_CLASS_ICON.ImageRectOffset)
	expect(icon.ImageRectSize).toBe(MOCK_CLASS_ICON.ImageRectSize)

	local displayName = findDisplayName()
	assert(displayName ~= nil, "expected DisplayName TextLabel to render")
	expect(displayName.Text).toBe("Stories")

	target:Destroy()
end)

test("omits the class icon when no icon is available while keeping labels", function()
	local target: Instance = Instance.new("Folder")
	target.Name = "EmbeddedTarget"

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Picker = React.createElement(InstancePicker, {
				value = target,
				onChanged = function() end,
				getClassIcon = function()
					return nil
				end,
			}),
		}))
	end)

	expect(findClassIcon()).toBeUndefined()

	local displayName = findDisplayName()
	assert(displayName ~= nil, "expected DisplayName TextLabel to render")
	expect(displayName.Text).toBe("EmbeddedTarget")

	target:Destroy()
end)

test("does not throw when StudioService lacks plugin permissions", function()
	local target: Instance = Instance.new("Folder")
	target.Name = "HeadlessTarget"

	expect(function()
		act(function()
			root:render(React.createElement(ContextProviders, {
				plugin = MockPlugin.new(),
			}, {
				Picker = React.createElement(InstancePicker, {
					value = target,
					onChanged = function() end,
				}),
			}))
		end)
	end).never.toThrow()

	local displayName = findDisplayName()
	assert(displayName ~= nil, "expected DisplayName TextLabel to render")
	expect(displayName.Text).toBe("HeadlessTarget")

	target:Destroy()
end)

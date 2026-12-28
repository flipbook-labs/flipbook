local StarterGui = game:GetService("StarterGui")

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
	container.Parent = StarterGui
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

local function findFullName(): TextLabel?
	local label = container:FindFirstChild("FullName", true)
	if label and label:IsA("TextLabel") then
		return label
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

test("applies filling, clipping, and end-truncation tags for long names and nested paths", function()
	local nestedRoot = Instance.new("Folder")
	nestedRoot.Name = "VeryLongWorkspaceNamespaceFolderForTruncation"
	nestedRoot.Parent = StarterGui

	local nestedChild = Instance.new("Folder")
	nestedChild.Name = "DeeplyNestedComponentsDirectoryForTesting"
	nestedChild.Parent = nestedRoot

	local target: Instance = Instance.new("ModuleScript")
	target.Name = "ExtremelyLongComponentStoryNameThatMustTruncateInsidePicker"
	target.Parent = nestedChild

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Picker = React.createElement(InstancePicker, {
				value = target,
				onChanged = function() end,
				getClassIcon = function()
					return MOCK_CLASS_ICON
				end,
			}),
		}))
	end)

	local picker = container:FindFirstChild("Picker", true)
	assert(picker and picker:IsA("GuiObject"), "expected Picker GuiObject to render")

	local selection = picker:FindFirstChild("Selection", true)
	assert(selection and selection:IsA("GuiObject"), "expected Selection GuiObject to render")

	local labels = picker:FindFirstChild("Labels", true)
	assert(labels and labels:IsA("GuiObject"), "expected Labels GuiObject to render")

	local displayName = findDisplayName()
	assert(displayName ~= nil, "expected DisplayName TextLabel to render")

	local fullName = findFullName()
	assert(fullName ~= nil, "expected FullName TextLabel to render")

	local clearButton = picker:FindFirstChild("PrimaryAction", true)
	assert(clearButton and clearButton:IsA("GuiObject"), "expected PrimaryAction button to render")

	expect(selection:HasTag("size-full")).toBe(true)
	expect(selection:HasTag("shrink")).toBe(true)
	expect(selection:HasTag("clip")).toBe(true)
	expect(labels:HasTag("size-full")).toBe(true)
	expect(labels:HasTag("shrink")).toBe(true)
	expect(labels:HasTag("clip")).toBe(true)

	expect(displayName.Visible).toBe(true)
	expect(fullName.Visible).toBe(true)
	expect(displayName:HasTag("size-full-0")).toBe(true)
	expect(displayName:HasTag("text-truncate-end")).toBe(true)
	expect(fullName:HasTag("size-full-0")).toBe(true)
	expect(fullName:HasTag("text-truncate-end")).toBe(true)
	expect(displayName.Text).toBe(target.Name)
	expect(fullName.Text).toBe(target:GetFullName())
	expect(clearButton.Visible).toBe(true)

	nestedRoot:Destroy()
end)

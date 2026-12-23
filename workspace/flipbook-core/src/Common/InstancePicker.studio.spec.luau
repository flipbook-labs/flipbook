local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Selection = game:GetService("Selection")
local StudioService = game:GetService("StudioService")

local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local InstancePicker = require("./InstancePicker")
local MockPlugin = require("@root/Testing/MockPlugin")
local clickAsync = require("@workspace/test-runner/src/studio/clickAsync")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local widget: DockWidgetPluginGui
local container: Frame
local root: ReactRoblox.RootType
local fixtureRoot: Folder
local previousSelection: { Instance }

beforeEach(function()
	widget = getTestWidget()
	previousSelection = Selection:Get()
	Selection:Set({})

	fixtureRoot = Instance.new("Folder")
	fixtureRoot.Name = "InstancePickerStudioSpecFixtures"
	fixtureRoot.Parent = ReplicatedStorage

	container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = widget

	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
	fixtureRoot:Destroy()
	Selection:Set(previousSelection)
end)

local function PickerHarness(props: { maxWidth: number?, initialValue: Instance? })
	local value, setValue = React.useState<<Instance?>>(props.initialValue)

	return React.createElement(Foundation.View, {
		tag = "size-full bg-surface-100 col align-x-center align-y-center padding-large",
	}, {
		Wrapper = React.createElement(Foundation.View, {
			tag = "size-full-0 auto-y",
			sizeConstraint = {
				MaxSize = Vector2.new(props.maxWidth or 360, math.huge),
			},
		}, {
			Picker = React.createElement(InstancePicker, {
				value = value,
				onChanged = setValue,
			}),
		}),
	})
end

local function findPicker(): GuiObject
	local picker = container:FindFirstChild("Picker", true)
	assert(picker and picker:IsA("GuiObject"), "expected Picker GuiObject to render")
	return picker
end

local function findClearButton(): GuiObject
	local button = container:FindFirstChild("PrimaryAction", true)
	assert(button and button:IsA("GuiObject"), "expected PrimaryAction button to render")
	return button
end

local function findClassIcon(): ImageLabel?
	local icon = container:FindFirstChild("ClassIcon", true)
	if icon and icon:IsA("ImageLabel") then
		return icon
	end
	return nil
end

local function pickInstance(target: Instance)
	local picker = findPicker()
	act(function()
		clickAsync(widget, picker)
		task.wait(0.25)
	end)

	act(function()
		Selection:Set({ target })
		task.wait(0.45)
	end)
end

test("displays native Studio Explorer class icons as different instances are picked", function()
	local folder = Instance.new("Folder")
	folder.Name = "Stories"
	folder.Parent = fixtureRoot

	local part = Instance.new("Part")
	part.Name = "PreviewPart"
	part.Parent = fixtureRoot

	local moduleScript = Instance.new("ModuleScript")
	moduleScript.Name = "Button.story"
	moduleScript.Parent = fixtureRoot

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Harness = React.createElement(PickerHarness),
		}))
		task.wait(0.35)
	end)

	expect(findClassIcon()).toBeUndefined()

	local targets: { Instance } = { folder, part, moduleScript }
	local seenOffsets: { [Vector2]: boolean } = {}

	for _, target in targets do
		pickInstance(target)

		local expected = StudioService:GetClassIcon(target.ClassName)
		local icon = findClassIcon()
		assert(icon ~= nil, `expected ClassIcon for {target.ClassName}`)
		expect(icon.Image).toBe(expected.Image)
		expect(icon.ImageRectOffset).toBe(expected.ImageRectOffset)
		expect(icon.ImageRectSize).toBe(expected.ImageRectSize)
		seenOffsets[icon.ImageRectOffset] = true

		local picker = findPicker()
		local clearButton = findClearButton()
		expect(clearButton.AbsolutePosition.X + clearButton.AbsoluteSize.X).toBeLessThanOrEqual(
			picker.AbsolutePosition.X + picker.AbsoluteSize.X
		)

		-- Clear selection before picking the next class so the reset path is covered too.
		act(function()
			clickAsync(widget, clearButton)
			task.wait(0.35)
		end)
		expect(findClassIcon()).toBeUndefined()
	end

	-- Re-select the ModuleScript at the end so the final frame shows a populated picker.
	pickInstance(moduleScript)
	expect(findClassIcon()).toBeDefined()

	local distinctCount = 0
	for _ in seenOffsets do
		distinctCount += 1
	end
	expect(distinctCount).toBe(3)
end)

test(
	"truncates long instance names and nested paths in a narrow picker while leaving room for the clear button",
	function()
		local nestedFolder = Instance.new("Folder")
		nestedFolder.Name = "VeryLongWorkspaceNamespaceFolderForTruncation"
		nestedFolder.Parent = fixtureRoot

		local deepFolder = Instance.new("Folder")
		deepFolder.Name = "DeeplyNestedComponentsDirectoryForTesting"
		deepFolder.Parent = nestedFolder

		local longModule: Instance = Instance.new("ModuleScript")
		longModule.Name = "ExtremelyLongComponentStoryNameThatMustTruncateInsidePicker"
		longModule.Parent = deepFolder

		act(function()
			root:render(React.createElement(ContextProviders, {
				plugin = MockPlugin.new(),
			}, {
				Harness = React.createElement(PickerHarness, {
					maxWidth = 200,
					initialValue = longModule,
				}),
			}))
		end)
		task.wait(0.35)

		local picker = findPicker()
		local clearButton = findClearButton()

		local labels = picker:FindFirstChild("Labels", true)
		assert(labels and labels:IsA("GuiObject"), "expected Labels GuiObject to render")

		local displayName = picker:FindFirstChild("DisplayName", true)
		assert(displayName and displayName:IsA("TextLabel"), "expected DisplayName TextLabel to render")

		local fullName = picker:FindFirstChild("FullName", true)
		assert(fullName and fullName:IsA("TextLabel"), "expected FullName TextLabel to render")

		expect(displayName.Visible).toBe(true)
		expect(fullName.Visible).toBe(true)
		expect(displayName:HasTag("text-truncate-end")).toBe(true)
		expect(fullName:HasTag("text-truncate-end")).toBe(true)
		expect(displayName.TextFits).toBe(false)
		expect(fullName.TextFits).toBe(false)

		expect(labels.AbsoluteSize.X).toBeGreaterThan(0)
		expect(displayName.AbsoluteSize.X).toBeGreaterThan(0)
		expect(displayName.AbsoluteSize.X).toBeLessThanOrEqual(labels.AbsoluteSize.X)
		expect(fullName.AbsoluteSize.X).toBeGreaterThan(0)
		expect(fullName.AbsoluteSize.X).toBeLessThanOrEqual(labels.AbsoluteSize.X)
		expect(clearButton.AbsolutePosition.X).toBeGreaterThanOrEqual(labels.AbsolutePosition.X + labels.AbsoluteSize.X)
		expect(clearButton.AbsolutePosition.X + clearButton.AbsoluteSize.X).toBeLessThanOrEqual(
			picker.AbsolutePosition.X + picker.AbsoluteSize.X
		)
	end
)

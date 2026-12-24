local RunService = game:GetService("RunService")
local Selection = game:GetService("Selection")
local UserInputService = game:GetService("UserInputService")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StoryInspector = require("@root/Inspector/StoryInspector")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local e = React.createElement

local widget: DockWidgetPluginGui
local container: Frame
local root: ReactRoblox.RootType
local previousSelection: { Instance }

beforeEach(function()
	widget = getTestWidget()
	previousSelection = Selection:Get()
	Selection:Set({})

	container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = widget

	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	root:unmount()
	RunService.Heartbeat:Wait()
	container:Destroy()
	Selection:Set(previousSelection)
end)

local function waitFrames(count: number)
	for _ = 1, count do
		RunService.Heartbeat:Wait()
	end
end

local function centerOf(guiObject: GuiObject): Vector2
	return guiObject.AbsolutePosition - widget.AbsolutePosition + guiObject.AbsoluteSize * 0.5
end

local function InspectorHarness(props: { isActive: boolean, onButtonClick: () -> () })
	local storyRoot, setStoryRoot = React.useState<<Instance?>>(nil)

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
	}, {
		StoryRoot = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ref = setStoryRoot,
		}, {
			Card = e("Frame", {
				Position = UDim2.fromOffset(60, 80),
				Size = UDim2.fromOffset(240, 140),
				BackgroundColor3 = Color3.fromRGB(40, 44, 52),
			}, {
				ActionButton = e("TextButton", {
					Position = UDim2.fromOffset(40, 40),
					Size = UDim2.fromOffset(140, 44),
					Text = "Click Me",
					[React.Event.Activated] = props.onButtonClick,
				}),
			}),
		}),

		Inspector = e(StoryInspector, {
			isActive = props.isActive,
			storyRoot = storyRoot,
		}),
	})
end

test("highlights hovered elements and selects them in Studio Explorer without activating story buttons", function()
	local buttonClicks = 0
	local function onButtonClick()
		buttonClicks += 1
	end

	root:render(e(ContextProviders, {
		plugin = MockPlugin.new(),
	}, {
		Harness = e(InspectorHarness, {
			isActive = true,
			onButtonClick = onButtonClick,
		}),
	}))
	waitFrames(5)

	local card = container:FindFirstChild("Card", true)
	local button = container:FindFirstChild("ActionButton", true)
	assert(card and card:IsA("GuiObject"), "expected Card to render")
	assert(button and button:IsA("GuiObject"), "expected ActionButton to render")

	local virtualInput = UserInputService:CreateVirtualInput(widget)

	-- Hover the nested button and verify both badges reflect it.
	local buttonCenter = centerOf(button)
	virtualInput:SendMousePosition(buttonCenter)
	waitFrames(5)

	local nameBadge = container:FindFirstChild("NameBadge", true)
	local dimensionsBadge = container:FindFirstChild("DimensionsBadge", true)
	assert(nameBadge and nameBadge:IsA("TextLabel"), "expected NameBadge while hovering button")
	assert(dimensionsBadge and dimensionsBadge:IsA("TextLabel"), "expected DimensionsBadge while hovering button")
	expect(nameBadge.Text).toBe("ActionButton · TextButton")
	expect(dimensionsBadge.Text).toBe("140 × 44")

	-- Click while inspecting: selects the button in Studio Explorer and does NOT fire its Activated callback.
	virtualInput:SendMouseButton(buttonCenter, Enum.UserInputType.MouseButton1, true)
	waitFrames(3)
	virtualInput:SendMouseButton(buttonCenter, Enum.UserInputType.MouseButton1, false)
	waitFrames(5)

	expect(Selection:Get()).toEqual({ button })
	expect(buttonClicks).toBe(0)

	-- Move to the Card's padding area outside the button: highlights and selects the Card.
	local cardPaddingPoint = card.AbsolutePosition - widget.AbsolutePosition + Vector2.new(12, 12)
	virtualInput:SendMousePosition(cardPaddingPoint)
	waitFrames(5)

	nameBadge = container:FindFirstChild("NameBadge", true)
	dimensionsBadge = container:FindFirstChild("DimensionsBadge", true)
	assert(nameBadge and nameBadge:IsA("TextLabel"), "expected NameBadge while hovering card")
	assert(dimensionsBadge and dimensionsBadge:IsA("TextLabel"), "expected DimensionsBadge while hovering card")
	expect(nameBadge.Text).toBe("Card · Frame")
	expect(dimensionsBadge.Text).toBe("240 × 140")

	virtualInput:SendMouseButton(cardPaddingPoint, Enum.UserInputType.MouseButton1, true)
	waitFrames(3)
	virtualInput:SendMouseButton(cardPaddingPoint, Enum.UserInputType.MouseButton1, false)
	waitFrames(5)

	expect(Selection:Get()).toEqual({ card })
	expect(buttonClicks).toBe(0)

	-- Positive control: disabling inspect mode restores normal button activation.
	root:render(e(ContextProviders, {
		plugin = MockPlugin.new(),
	}, {
		Harness = e(InspectorHarness, {
			isActive = false,
			onButtonClick = onButtonClick,
		}),
	}))
	waitFrames(5)

	virtualInput:SendMousePosition(buttonCenter)
	waitFrames(3)
	virtualInput:SendMouseButton(buttonCenter, Enum.UserInputType.MouseButton1, true)
	waitFrames(3)
	virtualInput:SendMouseButton(buttonCenter, Enum.UserInputType.MouseButton1, false)
	waitFrames(5)

	expect(buttonClicks).toBe(1)
end)

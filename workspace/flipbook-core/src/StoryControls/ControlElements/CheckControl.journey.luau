local RunService = game:GetService("RunService")

local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Storyteller = require("@pkg/Storyteller")

local CheckControl = require("./CheckControl")
local clickAsync = require("@workspace/test-runner/src/studio/clickAsync")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local widget: DockWidgetPluginGui
local container: Frame
local root: ReactRoblox.RootType

beforeEach(function()
	widget = getTestWidget()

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
end)

local function waitFrames(count: number)
	for _ = 1, count do
		RunService.Heartbeat:Wait()
	end
end

local function renderCheckControl(
	controlValue: { Storyteller.StoryControlValue },
	onChanged: (nextValue: { Storyteller.StoryControlValue }) -> ()
)
	root:render(React.createElement(Foundation.FoundationProvider, nil, {
		CheckControl = React.createElement(CheckControl, {
			controlSchema = Storyteller.createCheckControl({ "Red", "Green", "Blue" }),
			controlValue = controlValue,
			onChanged = onChanged,
		}),
	}))
	waitFrames(3)
end

local function getByText(text: string): GuiObject
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("TextLabel") and descendant.Text == text then
			return descendant
		end
	end
	error(`no TextLabel shows "{text}"`)
end

local function clickText(text: string)
	local label = getByText(text)
	clickAsync(widget, label)
	waitFrames(2)
end

test("clicking an unchecked item's label adds it to the value", function()
	local onChanged, onChangedFn = jest.fn()
	renderCheckControl({ "Red" }, onChangedFn)

	clickText("Green")

	expect(onChanged).toHaveBeenCalledTimes(1)
	expect(onChanged).toHaveBeenCalledWith({ "Red", "Green" })
end)

test("clicking a checked item's label removes it from the value", function()
	local onChanged, onChangedFn = jest.fn()
	renderCheckControl({ "Red", "Blue" }, onChangedFn)

	clickText("Red")

	expect(onChanged).toHaveBeenCalledTimes(1)
	expect(onChanged).toHaveBeenCalledWith({ "Blue" })
end)

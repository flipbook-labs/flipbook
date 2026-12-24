local RunService = game:GetService("RunService")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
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

local widget: LayerCollector
local container: Frame
local root: ReactRoblox.RootType

beforeEach(function()
	widget = getTestWidget()

	container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = widget

	if _G.__FLIPBOOK_PREVIEW_MODE__ == true then
		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 24)
		padding.PaddingBottom = UDim.new(0, 64)
		padding.PaddingLeft = UDim.new(0, 24)
		padding.PaddingRight = UDim.new(0, 24)
		padding.Parent = container
	end

	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	if _G.__FLIPBOOK_PREVIEW_MODE__ == true then
		task.wait(0.35)
	end
	root:unmount()
	RunService.Heartbeat:Wait()
	container:Destroy()
	FlipbookJourneys.virtualCursor.reset(widget)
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
	if _G.__FLIPBOOK_PREVIEW_MODE__ == true then
		task.wait(0.35)
	end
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
	clickAsync(widget, label, {
		isFastForward = _G.__FLIPBOOK_PREVIEW_MODE__ ~= true,
	})
	waitFrames(2)
	if _G.__FLIPBOOK_PREVIEW_MODE__ == true then
		task.wait(0.45)
	end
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

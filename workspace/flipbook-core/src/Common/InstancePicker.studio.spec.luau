local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local InstancePicker = require("./InstancePicker")
local MockPlugin = require("@root/Testing/MockPlugin")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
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
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

local function findPicker(): GuiObject
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("GuiObject") and descendant:HasTag("flipbook-instance-picker") then
			return descendant
		end
	end
	error("expected InstancePicker tagged with flipbook-instance-picker")
end

test("transitions through native Hover, Press, and Idle GuiState with zero React hover state", function()
	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Stage = React.createElement(Foundation.View, {
				tag = "size-full bg-surface-100 col align-x-center align-y-center padding-large",
			}, {
				Wrapper = React.createElement(Foundation.View, {
					tag = "size-full-0 auto-y",
					sizeConstraint = {
						MaxSize = Vector2.new(360, math.huge),
					},
				}, {
					Picker = React.createElement(InstancePicker, {
						value = workspace,
						onChanged = function() end,
					}),
				}),
			}),
		}))
		task.wait(0.3)
	end)

	local picker = findPicker()
	local waitElapsed = 0
	while picker.AbsoluteSize.X == 0 and waitElapsed < 2 do
		act(function()
			waitElapsed += RunService.Heartbeat:Wait()
		end)
	end

	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local outsidePos = Vector2.new(12, 12)
	local centerPos = picker.AbsolutePosition - widget.AbsolutePosition + picker.AbsoluteSize / 2

	local function moveSmoothly(fromPos: Vector2, toPos: Vector2, duration: number)
		local elapsed = 0
		while elapsed < duration do
			act(function()
				elapsed += RunService.Heartbeat:Wait()
				local t = math.clamp(elapsed / duration, 0, 1)
				virtualInput:SendMousePosition(fromPos:Lerp(toPos, t))
			end)
		end
		act(function()
			virtualInput:SendMousePosition(toPos)
			task.wait(0.25)
		end)
	end

	act(function()
		virtualInput:SendMousePosition(outsidePos)
		task.wait(0.35)
	end)
	expect(picker.GuiState).toBe(Enum.GuiState.Idle)

	moveSmoothly(outsidePos, centerPos, 0.3)
	act(function()
		task.wait(0.45)
	end)
	expect(picker.GuiState).toBe(Enum.GuiState.Hover)

	act(function()
		virtualInput:SendMouseButton(centerPos, Enum.UserInputType.MouseButton1, true)
		task.wait(0.45)
	end)
	expect(picker.GuiState).toBe(Enum.GuiState.Press)

	act(function()
		virtualInput:SendMouseButton(centerPos, Enum.UserInputType.MouseButton1, false)
		task.wait(0.35)
	end)

	moveSmoothly(centerPos, outsidePos, 0.3)
	act(function()
		task.wait(0.3)
	end)
	expect(picker.GuiState).toBe(Enum.GuiState.Idle)
end)

local UserInputService = game:GetService("UserInputService")

local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local PanelTypes = require("@root/Panels/types")
local ResizablePanel = require("@root/Panels/ResizablePanel")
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

local function waitFrames(count: number)
	for _ = 1, count do
		act(function()
			task.wait()
		end)
	end
end

local function findHandle(): GuiObject
	local detectors = container:QueryDescendants("UIDragDetector")
	assert(#detectors >= 1, "expected DragHandle UIDragDetector to mount")
	return detectors[1].Parent :: GuiObject
end

test("drag tracks pointer 1:1, releases cleanly, and ignores motion after release", function()
	local lastResizeEnd: Vector2? = nil

	act(function()
		root:render(React.createElement(Foundation.FoundationProvider, {
			overlayGui = widget :: GuiBase2d,
		}, {
			Panel = React.createElement(ResizablePanel, {
				initialSize = UDim2.new(0, 220, 1, 0),
				dragHandles = { PanelTypes.DragHandle.Right },
				minSize = Vector2.new(120, 0),
				maxSize = Vector2.new(500, math.huge),
				onResizeEnd = function(newSize)
					lastResizeEnd = newSize
				end,
			}),
		}))
	end)
	waitFrames(3)

	local handle = findHandle()
	local panelFrame = handle.Parent :: Frame
	local startPos = handle.AbsolutePosition - widget.AbsolutePosition + handle.AbsoluteSize / 2
	local draggedPos = startPos + Vector2.new(80, 0)
	local afterReleasePos = draggedPos + Vector2.new(90, 0)

	local virtualInput = UserInputService:CreateVirtualInput(widget)

	act(function()
		virtualInput:SendMousePosition(startPos)
		task.wait(0.08)
		virtualInput:SendMouseButton(startPos, Enum.UserInputType.MouseButton1, true)
		task.wait(0.08)
	end)
	act(function()
		virtualInput:SendMousePosition(draggedPos)
		task.wait(0.08)
	end)
	act(function()
		virtualInput:SendMouseButton(draggedPos, Enum.UserInputType.MouseButton1, false)
		task.wait(0.08)
	end)
	waitFrames(2)

	expect(lastResizeEnd).never.toBeNil()
	expect(math.abs(panelFrame.AbsoluteSize.X - 300)).toBeLessThanOrEqual(2)

	-- Moving the mouse after release must not keep resizing the panel.
	act(function()
		virtualInput:SendMousePosition(afterReleasePos)
		task.wait(0.08)
	end)
	waitFrames(2)

	expect(math.abs(panelFrame.AbsoluteSize.X - 300)).toBeLessThanOrEqual(2)
end)

test("dragging past minSize snaps closed and releasing ends the drag", function()
	local collapsedStates: { boolean } = {}

	act(function()
		root:render(React.createElement(Foundation.FoundationProvider, {
			overlayGui = widget :: GuiBase2d,
		}, {
			Panel = React.createElement(ResizablePanel, {
				initialSize = UDim2.new(0, 180, 1, 0),
				dragHandles = { PanelTypes.DragHandle.Right },
				minSize = Vector2.new(140, 0),
				maxSize = Vector2.new(500, math.huge),
				collapsible = true,
				collapsedSize = Vector2.zero,
				onCollapsedChange = function(isCollapsed)
					table.insert(collapsedStates, isCollapsed)
				end,
			}),
		}))
	end)
	waitFrames(3)

	local handle = findHandle()
	local panelFrame = handle.Parent :: Frame
	local startPos = handle.AbsolutePosition - widget.AbsolutePosition + handle.AbsoluteSize / 2
	local collapsedPos = Vector2.new(20, startPos.Y)
	local afterReleasePos = Vector2.new(260, startPos.Y)

	local virtualInput = UserInputService:CreateVirtualInput(widget)

	act(function()
		virtualInput:SendMousePosition(startPos)
		task.wait(0.08)
		virtualInput:SendMouseButton(startPos, Enum.UserInputType.MouseButton1, true)
		task.wait(0.08)
	end)
	act(function()
		virtualInput:SendMousePosition(collapsedPos)
		task.wait(0.08)
	end)
	act(function()
		virtualInput:SendMouseButton(collapsedPos, Enum.UserInputType.MouseButton1, false)
		task.wait(0.08)
	end)
	waitFrames(2)

	expect(panelFrame.AbsoluteSize.X).toBe(0)
	expect(collapsedStates[#collapsedStates]).toBe(true)

	-- Moving the mouse back right after release must NOT reopen the panel.
	act(function()
		virtualInput:SendMousePosition(afterReleasePos)
		task.wait(0.08)
	end)
	waitFrames(2)

	expect(panelFrame.AbsoluteSize.X).toBe(0)
end)

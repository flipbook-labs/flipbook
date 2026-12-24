local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local DragHandle = require("@root/Panels/DragHandle")
local PanelTypes = require("@root/Panels/types")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")

type Pluginlike = FlipbookRuntime.Pluginlike

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local widget: DockWidgetPluginGui
local container: Frame
local root: ReactRoblox.RootType
local heldVirtualInput: VirtualInput? = nil
local heldMousePos: Vector2? = nil

beforeEach(function()
	widget = getTestWidget()

	container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = widget

	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	if heldVirtualInput and heldMousePos then
		heldVirtualInput:SendMouseButton(heldMousePos, Enum.UserInputType.MouseButton1, false)
		heldVirtualInput = nil
		heldMousePos = nil
		RunService.Heartbeat:Wait()
	end
	root:unmount()
	RunService.Heartbeat:Wait()
	container:Destroy()
end)

local function waitFrames(count: number)
	for _ = 1, count do
		RunService.Heartbeat:Wait()
	end
end

local function createMouseTrackingPlugin(): (Pluginlike, { Icon: string })
	local mouse = {
		Icon = "",
	}

	local stub: Pluginlike = {
		GetMouse = function(): PluginMouse
			-- lute-lint-ignore(no_any)
			return mouse :: any
		end,
		GetSetting = function()
			return nil
		end,
		SetSetting = function() end,
		OpenScript = function() end,
	}

	return stub, mouse
end

local function findHandleFrame(): Frame
	local detector = container:FindFirstChild("DragDetector", true)
	assert(detector and detector:IsA("UIDragDetector"), "expected UIDragDetector to render")
	local handleFrame = detector.Parent
	assert(handleFrame and handleFrame:IsA("Frame"), "expected DragHandle Frame parent")
	return handleFrame
end

local function centerOf(guiObject: GuiObject): Vector2
	return guiObject.AbsolutePosition - widget.AbsolutePosition + guiObject.AbsoluteSize * 0.5
end

test("mirrors the resize cursor onto PluginMouse while hovered and clears it on leave", function()
	local plugin, mouse = createMouseTrackingPlugin()

	root:render(React.createElement(ContextProviders, {
		plugin = plugin,
	}, {
		Panel = React.createElement("Frame", {
			Position = UDim2.fromOffset(100, 100),
			Size = UDim2.fromOffset(200, 200),
			BackgroundTransparency = 1,
		}, {
			Handle = React.createElement(DragHandle, {
				handle = PanelTypes.DragHandle.Right,
				hoverIconX = "rbxassetid://111",
				hoverIconY = "rbxassetid://222",
				onDrag = function() end,
			}),
		}),
	}))
	waitFrames(4)

	local handleFrame = findHandleFrame()
	local virtualInput = UserInputService:CreateVirtualInput(widget)

	expect(mouse.Icon).toBe("")

	virtualInput:SendMousePosition(centerOf(handleFrame))
	waitFrames(4)
	expect(mouse.Icon).toBe("rbxassetid://111")

	virtualInput:SendMousePosition(Vector2.new(10, 10))
	waitFrames(4)
	expect(mouse.Icon).toBe("")
end)

test("keeps the resize cursor on PluginMouse while dragging outside the handle and clears it on release", function()
	local plugin, mouse = createMouseTrackingPlugin()
	local lastDelta: Vector2? = nil

	root:render(React.createElement(ContextProviders, {
		plugin = plugin,
	}, {
		Panel = React.createElement("Frame", {
			Position = UDim2.fromOffset(100, 100),
			Size = UDim2.fromOffset(200, 200),
			BackgroundTransparency = 1,
		}, {
			Handle = React.createElement(DragHandle, {
				handle = PanelTypes.DragHandle.Right,
				hoverIconX = "rbxassetid://111",
				hoverIconY = "rbxassetid://222",
				onDrag = function(delta: Vector2)
					lastDelta = delta
				end,
			}),
		}),
	}))
	waitFrames(4)

	local handleFrame = findHandleFrame()
	local startPos = centerOf(handleFrame)
	local draggedPos = startPos + Vector2.new(80, 0)
	local virtualInput = UserInputService:CreateVirtualInput(widget)

	virtualInput:SendMousePosition(startPos)
	waitFrames(4)
	expect(mouse.Icon).toBe("rbxassetid://111")

	virtualInput:SendMouseButton(startPos, Enum.UserInputType.MouseButton1, true)
	heldVirtualInput = virtualInput
	heldMousePos = startPos
	waitFrames(3)
	virtualInput:SendMousePosition(draggedPos)
	heldMousePos = draggedPos
	waitFrames(4)

	expect(mouse.Icon).toBe("rbxassetid://111")
	expect(lastDelta).toBeDefined()
	if lastDelta then
		expect(math.abs(lastDelta.X - 80)).toBeLessThanOrEqual(4)
		expect(lastDelta.Y).toBe(0)
	end

	virtualInput:SendMouseButton(draggedPos, Enum.UserInputType.MouseButton1, false)
	heldVirtualInput = nil
	heldMousePos = nil
	waitFrames(4)
	expect(mouse.Icon).toBe("")
end)

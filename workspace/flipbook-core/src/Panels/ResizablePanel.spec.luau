local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local PanelTypes = require("@root/Panels/types")
local ResizablePanel = require("@root/Panels/ResizablePanel")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local e = React.createElement

local screenGui: ScreenGui
local hostFrame: Frame
local root: ReactRoblox.RootType

beforeEach(function()
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ResizablePanelSpec"
	screenGui.Parent = CoreGui

	hostFrame = Instance.new("Frame")
	hostFrame.Name = "Host"
	hostFrame.Size = UDim2.fromOffset(800, 400)
	hostFrame.Parent = screenGui

	-- Give the GUI engine one Heartbeat to compute initial AbsoluteSize.
	task.wait()

	root = ReactRoblox.createRoot(hostFrame)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	screenGui:Destroy()
end)

local function findPanelFrame(): Frame
	local panel = hostFrame:FindFirstChild("Panel")
	assert(panel and panel:IsA("Frame"), "expected mounted ResizablePanel Frame")
	return panel
end

test("clamps width to preserve minRemainingSize when parent shrinks and restores when it grows", function()
	act(function()
		root:render(e(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Panel = e(ResizablePanel, {
				initialSize = UDim2.new(0, 400, 1, 0),
				dragHandles = { PanelTypes.DragHandle.Right },
				minSize = Vector2.new(160, 0),
				maxSize = Vector2.new(600, math.huge),
				minRemainingSize = Vector2.new(220, 0),
			}),
		}))
	end)

	local panel = findPanelFrame()
	expect(panel.Size.X.Offset).toBe(400)

	-- Parent shrinks to 500px: must leave 220px remaining, clamping panel to 280px.
	act(function()
		hostFrame.Size = UDim2.fromOffset(500, 400)
		task.wait()
	end)
	expect(panel.Size.X.Offset).toBe(280)

	-- Parent shrinks to 300px: 300 - 220 = 80 < minSize (160), so minSize wins.
	act(function()
		hostFrame.Size = UDim2.fromOffset(300, 400)
		task.wait()
	end)
	expect(panel.Size.X.Offset).toBe(160)

	-- Growing the parent back restores the full desired width.
	act(function()
		hostFrame.Size = UDim2.fromOffset(800, 400)
		task.wait()
	end)
	expect(panel.Size.X.Offset).toBe(400)
end)

test("applies updated initialSize after mount when saved settings load asynchronously", function()
	local function renderWithWidth(width: number)
		act(function()
			root:render(e(ContextProviders, {
				plugin = MockPlugin.new(),
			}, {
				Panel = e(ResizablePanel, {
					initialSize = UDim2.new(0, width, 1, 0),
					dragHandles = { PanelTypes.DragHandle.Right },
					minSize = Vector2.new(160, 0),
					maxSize = Vector2.new(600, math.huge),
				}),
			}))
		end)
	end

	renderWithWidth(260)
	local panel = findPanelFrame()
	expect(panel.Size.X.Offset).toBe(260)

	-- Saved sidebarWidth loads after initial mount and replaces the default.
	renderWithWidth(400)
	expect(panel.Size.X.Offset).toBe(400)
end)

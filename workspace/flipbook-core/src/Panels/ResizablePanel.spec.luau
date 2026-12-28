local StarterGui = game:GetService("StarterGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local PanelTypes = require("@root/Panels/types")
local ResizablePanel = require("@root/Panels/ResizablePanel")
local clampPanelAxis = require("@root/Panels/clampPanelAxis")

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
	screenGui.Parent = StarterGui

	hostFrame = Instance.new("Frame")
	hostFrame.Name = "Host"
	hostFrame.Size = UDim2.fromOffset(800, 400)
	hostFrame.Parent = screenGui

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

test("clamps panel axis to preserve minRemainingSize when parent shrinks and restores when it grows", function()
	-- Full parent width (800px) accommodates desired width (400px) with 400px remaining.
	expect(clampPanelAxis(400, 160, 600, 800, 220)).toBe(400)

	-- Shrinking parent to 500px leaves at most 500 - 220 = 280px for the panel.
	expect(clampPanelAxis(400, 160, 600, 500, 220)).toBe(280)

	-- Shrinking parent to 300px (300 - 220 = 80 < minSize 160) clamps at minSize.
	expect(clampPanelAxis(400, 160, 600, 300, 220)).toBe(160)

	-- Growing the parent back restores the full desired width.
	expect(clampPanelAxis(400, 160, 600, 800, 220)).toBe(400)

	-- Before layout (parent size 0 or nil), falls back to [minVal, maxVal].
	expect(clampPanelAxis(400, 160, 600, 0, 220)).toBe(400)
	expect(clampPanelAxis(750, 160, 600, nil, 220)).toBe(600)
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

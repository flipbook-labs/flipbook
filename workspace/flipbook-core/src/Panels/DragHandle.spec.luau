local StarterGui = game:GetService("StarterGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local DragHandle = require("@root/Panels/DragHandle")
local MockPlugin = require("@root/Testing/MockPlugin")
local PanelTypes = require("@root/Panels/types")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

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

local function findDragDetector(): UIDragDetector
	local detector = container:FindFirstChild("DragDetector", true)
	assert(detector and detector:IsA("UIDragDetector"), "expected UIDragDetector child to render")
	return detector
end

test("configures horizontal handle with TranslateLine, CustomOffset, and X cursor icons", function()
	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Handle = React.createElement(DragHandle, {
				handle = PanelTypes.DragHandle.Right,
				hoverIconX = "rbxassetid://111",
				hoverIconY = "rbxassetid://222",
				onDrag = function() end,
			}),
		}))
	end)

	local detector = findDragDetector()
	expect(detector.DragStyle).toBe(Enum.UIDragDetectorDragStyle.TranslateLine)
	expect(detector.DragAxis).toBe(Vector2.new(1, 0))
	expect(detector.ResponseStyle).toBe(Enum.UIDragDetectorResponseStyle.CustomOffset)
	expect(detector.CursorIcon).toBe("rbxassetid://111")
	expect(detector.ActivatedCursorIcon).toBe("rbxassetid://111")
end)

test("configures vertical handle with TranslateLine, CustomOffset, and Y cursor icons", function()
	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Handle = React.createElement(DragHandle, {
				handle = PanelTypes.DragHandle.Top,
				hoverIconX = "rbxassetid://111",
				hoverIconY = "rbxassetid://222",
				onDrag = function() end,
			}),
		}))
	end)

	local detector = findDragDetector()
	expect(detector.DragStyle).toBe(Enum.UIDragDetectorDragStyle.TranslateLine)
	expect(detector.DragAxis).toBe(Vector2.new(0, 1))
	expect(detector.ResponseStyle).toBe(Enum.UIDragDetectorResponseStyle.CustomOffset)
	expect(detector.CursorIcon).toBe("rbxassetid://222")
	expect(detector.ActivatedCursorIcon).toBe("rbxassetid://222")
end)

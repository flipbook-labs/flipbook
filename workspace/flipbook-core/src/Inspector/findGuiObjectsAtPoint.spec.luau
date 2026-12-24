local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")

local findGuiObjectsAtPoint = require("./findGuiObjectsAtPoint")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local screenGui: ScreenGui
local rootFrame: Frame

beforeEach(function()
	screenGui = Instance.new("ScreenGui")
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = CoreGui

	rootFrame = Instance.new("Frame")
	rootFrame.Name = "StoryRoot"
	rootFrame.Position = UDim2.fromOffset(0, 0)
	rootFrame.Size = UDim2.fromOffset(600, 600)
	rootFrame.Parent = screenGui
end)

afterEach(function()
	screenGui:Destroy()
end)

local function createFrame(props: {
	name: string,
	parent: Instance,
	position: Vector2,
	size: Vector2,
	zIndex: number?,
	visible: boolean?,
	clipsDescendants: boolean?,
	rotation: number?,
}): Frame
	local frame = Instance.new("Frame")
	frame.Name = props.name
	frame.Position = UDim2.fromOffset(props.position.X, props.position.Y)
	frame.Size = UDim2.fromOffset(props.size.X, props.size.Y)
	if props.zIndex ~= nil then
		frame.ZIndex = props.zIndex
	end
	if props.visible ~= nil then
		frame.Visible = props.visible
	end
	if props.clipsDescendants ~= nil then
		frame.ClipsDescendants = props.clipsDescendants
	end
	if props.rotation ~= nil then
		frame.Rotation = props.rotation
	end
	frame.Parent = props.parent
	return frame
end

test("picks the deepest nested child first and falls back to the parent outside the child", function()
	local card = createFrame({
		name = "Card",
		parent = rootFrame,
		position = Vector2.new(20, 20),
		size = Vector2.new(200, 120),
	})
	local inner = createFrame({
		name = "Inner",
		parent = card,
		position = Vector2.new(40, 30),
		size = Vector2.new(80, 50),
	})

	local childHits = findGuiObjectsAtPoint(rootFrame, Vector2.new(80, 60))
	expect(childHits).toEqual({ inner, card })

	local paddingHits = findGuiObjectsAtPoint(rootFrame, Vector2.new(30, 30))
	expect(paddingHits).toEqual({ card })
end)

test("excludes the root container itself and returns empty on misses", function()
	createFrame({
		name = "Box",
		parent = rootFrame,
		position = Vector2.new(100, 100),
		size = Vector2.new(50, 50),
	})

	local hits = findGuiObjectsAtPoint(rootFrame, Vector2.new(10, 10))
	expect(hits).toEqual({})
end)

test("orders overlapping siblings by ZIndex in Sibling mode", function()
	local back = createFrame({
		name = "Back",
		parent = rootFrame,
		position = Vector2.new(50, 50),
		size = Vector2.new(100, 100),
		zIndex = 1,
	})
	local highZ = createFrame({
		name = "HighZ",
		parent = rootFrame,
		position = Vector2.new(50, 50),
		size = Vector2.new(100, 100),
		zIndex = 5,
	})
	local middle = createFrame({
		name = "Middle",
		parent = rootFrame,
		position = Vector2.new(50, 50),
		size = Vector2.new(100, 100),
		zIndex = 2,
	})

	local hits = findGuiObjectsAtPoint(rootFrame, Vector2.new(80, 80))
	expect(hits).toEqual({ highZ, middle, back })
end)

test("respects Global ZIndexBehavior across nested hierarchies", function()
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global

	local containerA = createFrame({
		name = "ContainerA",
		parent = rootFrame,
		position = Vector2.new(40, 40),
		size = Vector2.new(120, 120),
		zIndex = 1,
	})
	local highChild = createFrame({
		name = "HighChild",
		parent = containerA,
		position = Vector2.new(10, 10),
		size = Vector2.new(80, 80),
		zIndex = 10,
	})
	local containerB = createFrame({
		name = "ContainerB",
		parent = rootFrame,
		position = Vector2.new(40, 40),
		size = Vector2.new(120, 120),
		zIndex = 3,
	})

	local hits = findGuiObjectsAtPoint(rootFrame, Vector2.new(70, 70))
	expect(hits).toEqual({ highChild, containerB, containerA })
end)

test("skips invisible elements and descendants of invisible ancestors", function()
	local visibleBox = createFrame({
		name = "VisibleBox",
		parent = rootFrame,
		position = Vector2.new(30, 30),
		size = Vector2.new(100, 100),
	})
	local hiddenParent = createFrame({
		name = "HiddenParent",
		parent = rootFrame,
		position = Vector2.new(30, 30),
		size = Vector2.new(100, 100),
		visible = false,
	})
	createFrame({
		name = "ChildOfHidden",
		parent = hiddenParent,
		position = Vector2.new(0, 0),
		size = Vector2.new(100, 100),
		visible = true,
	})

	local hits = findGuiObjectsAtPoint(rootFrame, Vector2.new(60, 60))
	expect(hits).toEqual({ visibleBox })
end)

test("excludes overflowing child regions clipped by ClipsDescendants", function()
	local clippedParent = createFrame({
		name = "ClippedParent",
		parent = rootFrame,
		position = Vector2.new(50, 50),
		size = Vector2.new(100, 100),
		clipsDescendants = true,
	})
	local overflowChild = createFrame({
		name = "OverflowChild",
		parent = clippedParent,
		position = Vector2.new(0, 0),
		size = Vector2.new(200, 100),
	})

	local insideHits = findGuiObjectsAtPoint(rootFrame, Vector2.new(100, 100))
	expect(insideHits).toEqual({ overflowChild, clippedParent })

	local clippedOutHits = findGuiObjectsAtPoint(rootFrame, Vector2.new(180, 100))
	expect(clippedOutHits).toEqual({})
end)

test("handles rotated GuiObjects accurately", function()
	-- 100x100 square centered at (150, 150) rotated 45 degrees forms a diamond
	-- with half-diagonal ~70.7px: (150, 150) is inside, (105, 105) is outside
	-- the diamond even though it lies inside the unrotated AABB (100..200).
	local rotated = createFrame({
		name = "Rotated",
		parent = rootFrame,
		position = Vector2.new(100, 100),
		size = Vector2.new(100, 100),
		rotation = 45,
	})

	expect(findGuiObjectsAtPoint(rootFrame, Vector2.new(150, 150))).toEqual({ rotated })
	expect(findGuiObjectsAtPoint(rootFrame, Vector2.new(105, 105))).toEqual({})
end)

test("skips zero-size elements and traverses Folder containers", function()
	local folder = Instance.new("Folder")
	folder.Name = "Group"
	folder.Parent = rootFrame

	local visibleChild = createFrame({
		name = "VisibleChild",
		parent = folder,
		position = Vector2.new(20, 20),
		size = Vector2.new(80, 40),
	})
	createFrame({
		name = "ZeroWidth",
		parent = folder,
		position = Vector2.new(20, 20),
		size = Vector2.new(0, 40),
	})

	expect(findGuiObjectsAtPoint(rootFrame, Vector2.new(20, 30))).toEqual({ visibleChild })
end)

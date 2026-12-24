local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local TreeView = require("./TreeView")
local createTreeNodeStore = require("./createTreeNodeStore")
local types = require("./types")

type TreeNodeIcon = types.TreeNodeIcon
type TreeNodeStore = types.TreeNodeStore

local TreeNodeIcon = types.TreeNodeIcon

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = CoreGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

local function createNode(name: string, icon: TreeNodeIcon, order: number?): TreeNodeStore
	local node = createTreeNodeStore()
	node.setName(name)
	node.setIcon(icon)
	node.setOrder(order)
	return node
end

local function renderTreeView(rootNode: TreeNodeStore)
	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			TreeView = React.createElement(TreeView, {
				root = rootNode,
			}),
		}))
	end)
end

test("sorts ordered rows before unordered rows without circular comparisons", function()
	local rootNode = createTreeNodeStore()
	rootNode.setName("<root>")

	local group = createNode("Buttons", TreeNodeIcon.Folder)
	group.setIsExpanded(true)
	group.parentTo(rootNode)

	local nestedStory = createNode("M", TreeNodeIcon.Story)
	local secondStory = createNode("A", TreeNodeIcon.Story, 2)
	local nestedFolder = createNode("Nested", TreeNodeIcon.Folder)
	local firstStory = createNode("Z", TreeNodeIcon.Story, 1)

	nestedStory.parentTo(group)
	secondStory.parentTo(group)
	nestedFolder.parentTo(group)
	firstStory.parentTo(group)

	renderTreeView(rootNode)

	expect(group.getChildren()).toEqual({
		firstStory,
		secondStory,
		nestedFolder,
		nestedStory,
	})

	local compare = rootNode.getSortOrder()
	assert(compare, "expected TreeView to install a sort comparator")

	local tieB = createNode("B", TreeNodeIcon.Story, 1)
	local tieA = createNode("A", TreeNodeIcon.Story, 1)
	local nodes = {
		firstStory,
		secondStory,
		nestedFolder,
		nestedStory,
		tieB,
		tieA,
	}

	for _, a in nodes do
		expect(compare(a, a)).toBe(false)
		for _, b in nodes do
			if compare(a, b) then
				expect(compare(b, a)).toBe(false)
				for _, c in nodes do
					if compare(b, c) then
						expect(compare(a, c)).toBe(true)
					end
				end
			end
		end
	end
end)

test("breaks equal-order ties by icon and name, and sorts unordered rows by icon then name", function()
	local rootNode = createTreeNodeStore()
	rootNode.setName("<root>")

	local orderedB = createNode("Beta", TreeNodeIcon.Story, 1)
	local orderedA = createNode("alpha", TreeNodeIcon.Story, 1)
	local folderZ = createNode("Zulu", TreeNodeIcon.Folder)
	local folderA = createNode("alpha", TreeNodeIcon.Folder)
	local storyB = createNode("Beta", TreeNodeIcon.Story)
	local storyA = createNode("alpha", TreeNodeIcon.Story)

	storyB.parentTo(rootNode)
	folderZ.parentTo(rootNode)
	orderedB.parentTo(rootNode)
	storyA.parentTo(rootNode)
	folderA.parentTo(rootNode)
	orderedA.parentTo(rootNode)

	renderTreeView(rootNode)

	expect(rootNode.getChildren()).toEqual({
		orderedA,
		orderedB,
		folderA,
		folderZ,
		storyA,
		storyB,
	})
end)

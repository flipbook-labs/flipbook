local JestGlobals = require("@pkg/JestGlobals")

local copyTreeNodeState = require("./copyTreeNodeState")
local createTreeNodeStore = require("./createTreeNodeStore")
local types = require("./types")

local expect = JestGlobals.expect
local test = JestGlobals.test

type TreeNodeStore = types.TreeNodeStore

local function createNode(instance: Instance?, parent: TreeNodeStore?)
	local node = createTreeNodeStore()
	node.setInstance(instance)
	if parent then
		node.parentTo(parent)
	end
	return node
end

test("copies the root's expanded and selected state", function()
	local from = createNode(nil)
	from.setIsExpanded(true)
	from.setIsSelected(true)
	local to = createNode(nil)

	copyTreeNodeState(from, to)

	expect(to.getIsExpanded()).toBe(true)
	expect(to.getIsSelected()).toBe(true)
end)

test("copies each descendant's state onto the node for the same Instance", function()
	local folder = Instance.new("Folder")
	local storyModule = Instance.new("ModuleScript")

	local from = createNode(nil)
	local fromFolder = createNode(folder, from)
	local fromStory = createNode(storyModule, fromFolder)
	fromFolder.setIsExpanded(true)
	fromStory.setIsSelected(true)

	local to = createNode(nil)
	local toFolder = createNode(folder, to)
	local toStory = createNode(storyModule, toFolder)

	copyTreeNodeState(from, to)

	expect(toFolder.getIsExpanded()).toBe(true)
	expect(toFolder.getIsSelected()).toBe(false)
	expect(toStory.getIsSelected()).toBe(true)
	expect(toStory.getIsExpanded()).toBe(false)
end)

test("matches nodes by Instance even when the tree's shape changed", function()
	local storyModule = Instance.new("ModuleScript")
	local newFolder = Instance.new("Folder")

	local from = createNode(nil)
	local fromStory = createNode(storyModule, from)
	fromStory.setIsSelected(true)

	-- The Story moved into a new folder since the first tree was built.
	local to = createNode(nil)
	local toFolder = createNode(newFolder, to)
	local toStory = createNode(storyModule, toFolder)

	copyTreeNodeState(from, to)

	expect(toStory.getIsSelected()).toBe(true)
	expect(toFolder.getIsExpanded()).toBe(false)
end)

test("leaves nodes for new Instances with their defaults", function()
	local expandedFolder = Instance.new("Folder")

	local from = createNode(nil)
	local fromFolder = createNode(expandedFolder, from)
	fromFolder.setIsExpanded(true)

	local to = createNode(nil)
	local toFolder = createNode(expandedFolder, to)
	local newStory = createNode(Instance.new("ModuleScript"), to)

	copyTreeNodeState(from, to)

	-- The matching folder took its state, so the copy ran.
	expect(toFolder.getIsExpanded()).toBe(true)
	expect(newStory.getIsExpanded()).toBe(false)
	expect(newStory.getIsSelected()).toBe(false)
end)

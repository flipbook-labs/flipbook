local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Storyteller = require("@pkg/Storyteller")

local TreeView = require("@root/TreeView")
local createTreeNodeForStoryModule = require("@root/Storybook/createTreeNodeForStoryModule")

local getAncestors = FlipbookStorage.getAncestors

type TreeNodeStore = TreeView.TreeNodeStore
type LoadedStorybook = Storyteller.LoadedStorybook

local function addStoryNode(storybookNode: TreeNodeStore, storybook: LoadedStorybook, storyModule: ModuleScript)
	local currentNode = createTreeNodeForStoryModule(storyModule)

	for _, ancestor in getAncestors(storyModule) do
		local existingNode = storybookNode.findFirstDescendant(function(descendant)
			return descendant.getInstance() == ancestor
		end)

		if existingNode then
			currentNode.parentTo(existingNode)
			break
		end

		if table.find(storybook.storyRoots, ancestor) then
			currentNode.parentTo(storybookNode)
			break
		end

		local node = TreeView.createTreeNodeStore()
		node.setName(ancestor.Name)
		node.setIcon(TreeView.TreeNodeIcon.Folder)
		node.setInstance(ancestor)

		currentNode.parentTo(node)
		currentNode = node
	end
end

--[[
	Removes the node, then any folders above it that it leaves empty. If the
	node still has child rows (such as a parent Story renamed so it's no longer
	a Story while a child Story remains beneath it), turns it into a folder row
	so the surviving children stay in place.
]]
local function removeStoryNode(storybookNode: TreeNodeStore, node: TreeNodeStore)
	if #node.getChildren() > 0 then
		local instance = node.getInstance()
		if instance then
			node.setName(instance.Name)
		end
		node.setIcon(TreeView.TreeNodeIcon.Folder)
		node.setIsSelected(false)
		return
	end

	local parent = node.getParent()
	node.parentTo(nil)

	while
		parent
		and parent ~= storybookNode
		and parent.getIcon() == TreeView.TreeNodeIcon.Folder
		and #parent.getChildren() == 0
	do
		local grandparent = parent.getParent()
		parent.parentTo(nil)
		parent = grandparent
	end
end

--[[
	Makes a Storybook node's rows match the Story modules under its story
	roots. Stories without a row yet are added, inside a row for each
	folder between them and their story root. Rows for Stories that are gone
	are removed, including a module renamed so it no longer ends in
	`.story`. A Story renamed to another `.story` name keeps its row, which
	takes the new name.

	Rows that stay are the same nodes, so they keep their state, such as
	being selected or expanded.
]]
local function syncStoryNodes(storybookNode: TreeNodeStore, storybook: LoadedStorybook)
	local storyModules = Storyteller.findStoryModulesForStorybook(storybook)

	local storyNodes: { [Instance]: TreeNodeStore } = {}
	local folderNodes: { [Instance]: TreeNodeStore } = {}
	for _, descendant in storybookNode.getDescendants() do
		local instance = descendant.getInstance()
		if not instance then
			continue
		end
		if descendant.getIcon() == TreeView.TreeNodeIcon.Story then
			storyNodes[instance] = descendant
		elseif descendant.getIcon() == TreeView.TreeNodeIcon.Folder then
			folderNodes[instance] = descendant
		end
	end

	local seenModules: { [Instance]: boolean } = {}
	for _, storyModule in storyModules do
		if seenModules[storyModule] then
			continue
		end
		seenModules[storyModule] = true

		local existingNode = storyNodes[storyModule]
		if existingNode then
			local name = storyModule.Name:gsub("%.story", "")
			existingNode.setName(name)
			storyNodes[storyModule] = nil
		elseif folderNodes[storyModule] then
			local existingFolder = folderNodes[storyModule]
			local name = storyModule.Name:gsub("%.story", "")
			existingFolder.setName(name)
			existingFolder.setIcon(TreeView.TreeNodeIcon.Story)
		else
			addStoryNode(storybookNode, storybook, storyModule)
		end
	end

	-- Whatever's left has no Story module under the story roots anymore.
	for _, node in storyNodes do
		removeStoryNode(storybookNode, node)
	end
end

return syncStoryNodes

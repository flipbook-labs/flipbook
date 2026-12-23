local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Storyteller = require("@pkg/Storyteller")

local TreeView = require("@root/TreeView")
local createTreeNodeForStoryModule = require("@root/Storybook/createTreeNodeForStoryModule")

local getAncestors = FlipbookStorage.getAncestors

type TreeNodeStore = TreeView.TreeNodeStore
type LoadedStorybook = Storyteller.LoadedStorybook

local function getAncestorChain(storybook: LoadedStorybook, storyModule: ModuleScript): { Instance }
	local chain: { Instance } = {}
	for _, ancestor in getAncestors(storyModule) do
		if table.find(storybook.storyRoots, ancestor) then
			return chain
		end
		table.insert(chain, ancestor)
	end
	return {}
end

local function pruneEmptyFolderChain(storybookNode: TreeNodeStore, folder: TreeNodeStore?)
	local current = folder
	while
		current
		and current ~= storybookNode
		and current.getParent() ~= nil
		and current.getIcon() == TreeView.TreeNodeIcon.Folder
		and #current.getChildren() == 0
	do
		local parent = current.getParent()
		current.parentTo(nil)
		current = parent
	end
end

--[[
	Removes a Story node, then any empty folder rows above it. If the node
	still has child rows (such as a parent Story renamed so it is no longer a
	Story while a child Story remains beneath it), it becomes a deselected
	folder row with the instance's full name so its children stay in place. If
	those children are also removed during the same sync, pruning clears the
	folder row once it becomes empty.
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
	pruneEmptyFolderChain(storybookNode, parent)
end

--[[
	Syncs a Storybook node's Story and folder rows with the Story modules
	Storyteller finds under its story roots. Each Story is placed under rows
	for the ancestors between it and its nearest story root, reusing existing
	nodes so surviving Story and folder rows keep their selection and expansion
	state as they are renamed or reparented.

	Stories that Storyteller no longer returns are removed, or turned into
	deselected folder rows when child rows remain beneath them. Any folder rows
	left empty by removals or reparenting are pruned.
]]
local function syncStoryNodes(storybookNode: TreeNodeStore, storybook: LoadedStorybook)
	local storyModules = Storyteller.findStoryModulesForStorybook(storybook)

	local nodesByInstance: { [Instance]: TreeNodeStore } = {}
	local staleStoryNodes: { [Instance]: TreeNodeStore } = {}
	local folderNodes: { [Instance]: TreeNodeStore } = {}

	for _, descendant in storybookNode.getDescendants() do
		local instance = descendant.getInstance()
		if not instance then
			continue
		end
		nodesByInstance[instance] = descendant
		if descendant.getIcon() == TreeView.TreeNodeIcon.Story then
			staleStoryNodes[instance] = descendant
		elseif descendant.getIcon() == TreeView.TreeNodeIcon.Folder then
			folderNodes[instance] = descendant
		end
	end

	local function placeStoryNode(node: TreeNodeStore, storyModule: ModuleScript)
		local chain = getAncestorChain(storybook, storyModule)
		local parentNode = storybookNode

		for index = #chain, 1, -1 do
			local ancestor = chain[index]
			local existingAncestor = nodesByInstance[ancestor]
			local ancestorNode: TreeNodeStore
			if existingAncestor then
				ancestorNode = existingAncestor
				if ancestorNode.getIcon() == TreeView.TreeNodeIcon.Folder then
					ancestorNode.setName(ancestor.Name)
				end
			else
				ancestorNode = TreeView.createTreeNodeStore()
				ancestorNode.setName(ancestor.Name)
				ancestorNode.setIcon(TreeView.TreeNodeIcon.Folder)
				ancestorNode.setInstance(ancestor)
				nodesByInstance[ancestor] = ancestorNode
				folderNodes[ancestor] = ancestorNode
			end
			ancestorNode.parentTo(parentNode)
			parentNode = ancestorNode
		end

		node.parentTo(parentNode)
	end

	local seenModules: { [Instance]: boolean } = {}
	for _, storyModule in storyModules do
		if seenModules[storyModule] then
			continue
		end
		seenModules[storyModule] = true

		local node = nodesByInstance[storyModule]
		if node then
			local name = storyModule.Name:gsub("%.story", "")
			node.setName(name)
			node.setIcon(TreeView.TreeNodeIcon.Story)
			staleStoryNodes[storyModule] = nil
		else
			node = createTreeNodeForStoryModule(storyModule)
			nodesByInstance[storyModule] = node
		end

		placeStoryNode(node, storyModule)
	end

	-- Whatever is left has no Story module under the story roots anymore.
	for _, node in staleStoryNodes do
		removeStoryNode(storybookNode, node)
	end

	-- Reparenting surviving rows can leave old folders empty even when no
	-- Story was removed.
	for _, folderNode in folderNodes do
		pruneEmptyFolderChain(storybookNode, folderNode)
	end
end

return syncStoryNodes

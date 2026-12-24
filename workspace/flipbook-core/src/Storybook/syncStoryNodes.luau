local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Storyteller = require("@pkg/Storyteller")

local TreeView = require("@root/TreeView")
local createTreeNodeForStoryModule = require("@root/Storybook/createTreeNodeForStoryModule")

local getAncestors = FlipbookStorage.getAncestors

type TreeNodeStore = TreeView.TreeNodeStore
type LoadedStorybook = Storyteller.LoadedStorybook
type StoryModuleRecord = Storyteller.StoryModuleRecord
type StoryModuleRecords = Storyteller.StoryModuleRecords

local function getRecordForModule(
	storybook: LoadedStorybook,
	records: StoryModuleRecords?,
	storyModule: ModuleScript
): StoryModuleRecord?
	local recordsForStorybook = if records then records[storybook.source] else nil
	return if recordsForStorybook then recordsForStorybook[storyModule] else nil
end

--[[
	In Roblox's hierarchy, an Instance cannot be its own parent, so a row that
	shares its parent's Instance is always a Story entry inside a multi-story
	group. Skipping those rows keeps ancestor lookups and module indexing
	pointed at the group row itself.
]]
local function isStoryEntryChild(node: TreeNodeStore): boolean
	local instance = node.getInstance()
	local parent = node.getParent()
	return instance ~= nil and parent ~= nil and parent.getInstance() == instance
end

local function isMultiStoryGroup(node: TreeNodeStore): boolean
	local instance = node.getInstance()
	if not instance or node.getIcon() ~= TreeView.TreeNodeIcon.Folder then
		return false
	end
	for _, child in node.getChildren() do
		if child.getInstance() == instance and child.getIcon() == TreeView.TreeNodeIcon.Story then
			return true
		end
	end
	return false
end

local function addStoryNode(
	storybookNode: TreeNodeStore,
	storybook: LoadedStorybook,
	storyModule: ModuleScript,
	record: StoryModuleRecord?
)
	local currentNode = createTreeNodeForStoryModule(storyModule, record)

	for _, ancestor in getAncestors(storyModule) do
		local existingNode = storybookNode.findFirstDescendant(function(descendant)
			return descendant.getInstance() == ancestor and not isStoryEntryChild(descendant)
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

local function promoteFolderToStoryNode(
	existingFolder: TreeNodeStore,
	storyModule: ModuleScript,
	record: StoryModuleRecord?
)
	local template = createTreeNodeForStoryModule(storyModule, record)
	existingFolder.setName(template.getName())
	existingFolder.setIcon(template.getIcon())
	existingFolder.setStoryId(template.getStoryId())

	for _, child in template.getChildren() do
		child.parentTo(existingFolder)
	end
end

--[[
	Removes a Story module's row once the module is no longer a Story under the
	Storybook. For a multi-story group, its own Story entry rows are removed
	first. If other child rows remain beneath it (for example, a separate nested
	`.story` ModuleScript under a parent module that was renamed so it is no
	longer a Story), the row becomes a plain folder row so those surviving
	children stay in place. Otherwise the row is detached, along with any empty
	ancestor folder rows up to `storybookNode`.
]]
local function removeStoryNode(storybookNode: TreeNodeStore, node: TreeNodeStore)
	local instance = node.getInstance()
	if instance then
		for _, child in node.getChildren() do
			if child.getInstance() == instance then
				child.setIsSelected(false)
				child.parentTo(nil)
			end
		end
	end

	if #node.getChildren() > 0 then
		if instance then
			node.setName(instance.Name)
		end
		node.setIcon(TreeView.TreeNodeIcon.Folder)
		node.setStoryId(nil)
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
	Syncs a Storybook node's Story rows with the Story modules currently under
	its story roots. Modules without a row yet are added inside folder rows up
	to their story root; a module already represented as a plain folder row is
	promoted in place. Modules that are gone are removed (or turned back into a
	plain folder row if nested child Stories remain beneath them). Existing
	single-story rows take a renamed module's `.story` name, while multi-story
	group rows take their loaded record's name when `records` has one.

	When `records` is provided, added, promoted, and multi-story rows use their
	loaded record so multi-story modules appear as folder groups with one child
	row per Story and single-story rows carry their Story id. Rows that stay are
	reused so they keep their selection and expansion state.
]]
local function syncStoryNodes(storybookNode: TreeNodeStore, storybook: LoadedStorybook, records: StoryModuleRecords?)
	local storyModules = Storyteller.findStoryModulesForStorybook(storybook)

	local storyNodes: { [Instance]: TreeNodeStore } = {}
	local folderNodes: { [Instance]: TreeNodeStore } = {}
	for _, descendant in storybookNode.getDescendants() do
		local instance = descendant.getInstance()
		if not instance or isStoryEntryChild(descendant) then
			continue
		end
		if descendant.getIcon() == TreeView.TreeNodeIcon.Story or isMultiStoryGroup(descendant) then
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

		local record = getRecordForModule(storybook, records, storyModule)
		local existingNode = storyNodes[storyModule]
		if existingNode then
			if existingNode.getIcon() == TreeView.TreeNodeIcon.Story then
				local name = storyModule.Name:gsub("%.story", "")
				existingNode.setName(name)
			elseif record and record.status == "Loaded" and #record.stories > 1 then
				existingNode.setName(record.name)
			end
			storyNodes[storyModule] = nil
		elseif folderNodes[storyModule] then
			promoteFolderToStoryNode(folderNodes[storyModule], storyModule, record)
			folderNodes[storyModule] = nil
		else
			addStoryNode(storybookNode, storybook, storyModule, record)
		end
	end

	-- Whatever's left has no Story module under the story roots anymore.
	for _, node in storyNodes do
		removeStoryNode(storybookNode, node)
	end
end

return syncStoryNodes

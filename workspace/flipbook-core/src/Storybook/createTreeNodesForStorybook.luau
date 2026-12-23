local Storyteller = require("@pkg/Storyteller")

local TreeView = require("@root/TreeView")
local syncStoryNodes = require("@root/Storybook/syncStoryNodes")

type TreeNodeStore = TreeView.TreeNodeStore
type LoadedStorybook = Storyteller.LoadedStorybook

local function createTreeNodesForStorybook(storybook: LoadedStorybook): TreeNodeStore
	local root = TreeView.createTreeNodeStore()
	root.setName(if storybook.name then storybook.name else "Unnamed Storybook")
	root.setIcon(TreeView.TreeNodeIcon.Storybook)
	root.setInstance(storybook.source)

	syncStoryNodes(root, storybook)

	return root
end

return createTreeNodesForStorybook

local Charm = require("@pkg/Charm")

local types = require("@root/TreeView/types")

type TreeNodeStore = types.TreeNodeStore

--[[
	Copies whether each node is expanded or selected from one tree onto another
	built from the same Instances. The two roots are matched to each other, and
	every other node is matched by its Instance, so a node whose Instance was
	renamed keeps its state and a node for a new Instance keeps its defaults.
]]
local function copyTreeNodeState(from: TreeNodeStore, to: TreeNodeStore)
	to.setIsExpanded(Charm.untracked(from.getIsExpanded))
	to.setIsSelected(Charm.untracked(from.getIsSelected))

	local fromNodeByInstance: { [Instance]: TreeNodeStore } = {}
	for _, descendant in Charm.untracked(from.getDescendants) do
		local instance = Charm.untracked(descendant.getInstance)
		if instance then
			fromNodeByInstance[instance] = descendant
		end
	end

	for _, descendant in Charm.untracked(to.getDescendants) do
		local instance = Charm.untracked(descendant.getInstance)
		local fromNode = if instance then fromNodeByInstance[instance] else nil
		if fromNode then
			descendant.setIsExpanded(Charm.untracked(fromNode.getIsExpanded))
			descendant.setIsSelected(Charm.untracked(fromNode.getIsSelected))
		end
	end
end

return copyTreeNodeState

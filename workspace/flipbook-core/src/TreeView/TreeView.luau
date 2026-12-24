local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")

local TreeNode = require("@root/TreeView/TreeNode")
local types = require("@root/TreeView/types")
local useTreeNodeFilter = require("@root/TreeView/useTreeNodeFilter")

local useSignalState = ReactCharm.useSignalState
local useEffect = React.useEffect

type TreeNodeStore = types.TreeNodeStore
type TreeNodeFilter = types.TreeNodeFilter

export type Props = {
	root: TreeNodeStore,
	filter: TreeNodeFilter?,
	layoutOrder: number?,
}

local function compareTreeNodes(a: TreeNodeStore, b: TreeNodeStore): boolean
	local aOrder = a.getOrder()
	local bOrder = b.getOrder()

	if aOrder ~= nil or bOrder ~= nil then
		if aOrder == nil then
			return false
		elseif bOrder == nil then
			return true
		elseif aOrder ~= bOrder then
			return aOrder < bOrder
		end
	end

	local aIcon = a.getIcon() or ""
	local bIcon = b.getIcon() or ""
	if aIcon ~= bIcon then
		return aIcon < bIcon
	end

	return a.getName():lower() < b.getName():lower()
end

local function TreeView(props: Props)
	local rootNodeChildren = useSignalState(props.root.getChildren)

	useTreeNodeFilter(props.root, props.filter)

	useEffect(function()
		props.root.setSortOrder(compareTreeNodes)
	end, { props.root })

	local children: { [string]: React.Node } = {}
	for index, node in rootNodeChildren do
		children[node.id] = React.createElement(TreeNode, {
			node = node,
			LayoutOrder = index,
		})
	end

	return React.createElement(Foundation.View, {
		tag = "auto-xy col",
		LayoutOrder = props.layoutOrder,
	}, children)
end

return TreeView

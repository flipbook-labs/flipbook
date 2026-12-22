local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PinnedInstanceStore = require("@root/Storybook/PinnedInstanceStore")
local TreeView = require("@root/TreeView")
local createTreeNodeForStoryModule = require("@root/Storybook/createTreeNodeForStoryModule")
local createTreeNodesForStorybook = require("@root/Storybook/createTreeNodesForStorybook")
local doesTreeNodeMatchSearch = require("@root/Storybook/doesTreeNodeMatchSearch")
local findTreeNodeFromPath = require("@root/TreeView/findTreeNodeFromPath")
local syncStoryNodes = require("@root/Storybook/syncStoryNodes")
local useLastOpenedStory = require("@root/Storybook/useLastOpenedStory")
local usePrevious = require("@root/Common/usePrevious")

type TreeNodeStore = TreeView.TreeNodeStore

local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useRef = React.useRef
local useSignalState = ReactCharm.useSignalState
local useStorybooks = Storyteller.useStorybooks
local useOrphanedStoryModules = Storyteller.useOrphanedStoryModules

export type Props = {
	searchTerm: string?,
	layoutOrder: number?,
}

local function StorybookTreeView(props: Props)
	local flipbookStore = FlipbookStoreContext.use()
	local lastOpenedStory, setLastOpenedStory = useLastOpenedStory()
	local storybooks = useStorybooks()
	local orphanedStoryModules = useOrphanedStoryModules()

	local pinnedInstanceStore = useSignalState(PinnedInstanceStore.get)
	local pinnedInstanceStoreRef = useRef(pinnedInstanceStore)
	pinnedInstanceStoreRef.current = pinnedInstanceStore

	local availableNodeBySource = useRef<<{ [Instance]: TreeNodeStore }>>({})
	local unavailableNodeBySource = useRef<<{ [Instance]: TreeNodeStore }>>({})
	local orphanNodeByModule = useRef<<{ [ModuleScript]: TreeNodeStore }>>({})
	local storybookSourceByNodeId = useRef<<{ [string]: Instance }>>({})
	local unavailableSourceByNodeId = useRef<<{ [string]: Instance }>>({})

	local rootNode = useMemo(function()
		local node = TreeView.createTreeNodeStore()
		node.setName("<root>")
		return node
	end, {})

	local pinned = useMemo(function()
		local node = TreeView.createTreeNodeStore()
		node.setName("Pinned")
		node.setIcon(TreeView.TreeNodeIcon.Pin)
		node.setIsExpanded(true)
		node.setIsVisible(false)
		node.parentTo(rootNode)

		return node
	end, { rootNode })

	local unavailableStorybooks = useMemo(function()
		local node = TreeView.createTreeNodeStore()
		node.setName("Unavailable Storybooks")
		node.setIcon(TreeView.TreeNodeIcon.Folder)
		node.setIsVisible(false)
		node.parentTo(rootNode)

		return node
	end, { rootNode })

	local unknownStories = useMemo(function()
		local node = TreeView.createTreeNodeStore()
		node.setName("Unknown Stories")
		node.setIcon(TreeView.TreeNodeIcon.Folder)
		node.setIsVisible(false)
		node.parentTo(rootNode)

		return node
	end, { rootNode })

	local reconciler = useMemo(
		function()
			return FlipbookStoryteller.createStorybookDiscoveryReconciler({
				onAvailableAdded = function(storybook)
					local node = createTreeNodesForStorybook(storybook)
					availableNodeBySource.current[storybook.source] = node
					storybookSourceByNodeId.current[node.id] = storybook.source

					if pinnedInstanceStoreRef.current.isPinned(storybook.source) then
						node.setIsPinned(true)
						node.parentTo(pinned)
					else
						node.parentTo(rootNode)
					end
				end,
				onAvailableUpdated = function(storybook)
					local node = availableNodeBySource.current[storybook.source]
					if node then
						syncStoryNodes(node, storybook)
					end
				end,
				onAvailableRemoved = function(source)
					local node = availableNodeBySource.current[source]
					if node then
						node.parentTo(nil)
						availableNodeBySource.current[source] = nil
						storybookSourceByNodeId.current[node.id] = nil
					end
				end,
				onUnavailableAdded = function(unavailableStorybook)
					local node = TreeView.createTreeNodeStore()
					node.setName(unavailableStorybook.storybook.name)
					node.setIcon(TreeView.TreeNodeIcon.Alert)
					node.parentTo(unavailableStorybooks)

					unavailableNodeBySource.current[unavailableStorybook.storybook.source] = node
					unavailableSourceByNodeId.current[node.id] = unavailableStorybook.storybook.source
				end,
				onUnavailableRemoved = function(source)
					local node = unavailableNodeBySource.current[source]
					if node then
						node.parentTo(nil)
						unavailableNodeBySource.current[source] = nil
						unavailableSourceByNodeId.current[node.id] = nil
					end
				end,
				onOrphanAdded = function(orphan)
					local node = createTreeNodeForStoryModule(orphan)
					node.parentTo(unknownStories)
					orphanNodeByModule.current[orphan] = node
				end,
				onOrphanRemoved = function(orphan)
					local node = orphanNodeByModule.current[orphan]
					if node then
						node.parentTo(nil)
						orphanNodeByModule.current[orphan] = nil
					end
				end,
			})
		end,
		{
			pinned,
			rootNode,
			unavailableStorybooks,
			unknownStories,
		} :: { unknown }
	)

	local pinnedChildren = useSignalState(pinned.getChildren)
	local pinnedNodes = useSignalState(rootNode.getPinnedDescendants)
	local prevPinnedNodes = usePrevious(pinnedNodes)

	local selectedNode = useSignalState(rootNode.getSelectedDescendants)[1]
	local prevSelectedNode: TreeNodeStore? = usePrevious(selectedNode)

	local filter = useCallback(function(node: TreeNodeStore)
		if not props.searchTerm or props.searchTerm == "" then
			return false
		end

		return not doesTreeNodeMatchSearch(node.getName(), props.searchTerm)
	end, { props.searchTerm })

	-- There can be pinned paths that were never part of the current DataModel,
	-- so only show the "Pinned" root if there are children to show.
	useEffect(function()
		pinned.setIsVisible(#pinnedChildren > 0)
	end, { pinnedChildren } :: { unknown })

	-- Move nodes under the Pinned root once their instance becomes pinned.
	useEffect(
		function()
			if pinnedNodes ~= prevPinnedNodes then
				if prevPinnedNodes then
					for _, node in prevPinnedNodes do
						if not node.getIsPinned() then
							node.parentTo(rootNode)
						end
					end
				end

				for _, node in pinnedNodes do
					node.parentTo(pinned)
				end
			end
		end,
		{
			pinnedNodes,
			prevPinnedNodes,
			pinned,
			rootNode,
		} :: { unknown }
	)

	useEffect(
		function()
			unavailableStorybooks.setIsVisible(#storybooks.unavailable > 0)
			unknownStories.setIsVisible(#orphanedStoryModules > 0)

			reconciler.reconcile({
				available = storybooks.available,
				unavailable = storybooks.unavailable,
				orphanedStories = orphanedStoryModules,
			})
		end,
		{
			reconciler,
			storybooks.available,
			storybooks.unavailable,
			orphanedStoryModules,
			unavailableStorybooks,
			unknownStories,
		} :: { unknown }
	)

	useEffect(function()
		return function()
			reconciler.destroy()
		end
	end, { reconciler })

	-- Open the requested story, or reopen the story from the previous session.
	local wasInitialStoryOpened = useRef(false)
	local descendants = useSignalState(rootNode.getDescendants)
	useEffect(
		function()
			if wasInitialStoryOpened.current then
				return
			end

			local launchData = flipbookStore.getLaunchData()
			local storyPath = if launchData then launchData.story else nil
			local node = if storyPath
				then findTreeNodeFromPath(rootNode, storyPath)
				elseif lastOpenedStory then rootNode.findFirstDescendant(function(descendant)
					return descendant.getInstance() == lastOpenedStory
				end)
				else nil

			if node and node.getIcon() == TreeView.TreeNodeIcon.Story then
				wasInitialStoryOpened.current = true
				if not node.getIsSelected() then
					node.activate()
				end
				node.expandUp()
			end
		end,
		{
			flipbookStore,
			lastOpenedStory,
			rootNode,
			-- This value isn't used in the effect body but is necessary so that
			-- the effect runs again while the target story is still being added.
			descendants,
		} :: { unknown }
	)

	useEffect(
		function()
			if selectedNode ~= prevSelectedNode then
				if selectedNode == nil then
					flipbookStore.openStory(nil, nil)
					return
				end

				local icon = selectedNode.getIcon()
				local instance = selectedNode.getInstance()

				if icon == TreeView.TreeNodeIcon.Story and instance and instance:IsA("ModuleScript") then
					local storybookNode = selectedNode.findFirstAncestor(function(ancestor)
						return ancestor.getIcon() == TreeView.TreeNodeIcon.Storybook
					end)

					local storybookSource = if storybookNode
						then storybookSourceByNodeId.current[storybookNode.id]
						else nil
					local storybook = if storybookSource then reconciler.getAvailableStorybook(storybookSource) else nil

					flipbookStore.openStory(instance, storybook)
					setLastOpenedStory(instance)
				elseif icon == TreeView.TreeNodeIcon.Alert then
					local unavailableSource = unavailableSourceByNodeId.current[selectedNode.id]
					local unavailableStorybook = if unavailableSource
						then reconciler.getUnavailableStorybook(unavailableSource)
						else nil
					if unavailableStorybook then
						flipbookStore.showUnavailableStorybook(unavailableStorybook)
					end
				end
			end
		end,
		{
			flipbookStore,
			reconciler,
			selectedNode,
			prevSelectedNode,
			setLastOpenedStory,
		} :: { unknown }
	)

	return React.createElement(TreeView.TreeView, {
		root = rootNode,
		filter = if props.searchTerm and props.searchTerm ~= "" then filter else nil,
		layoutOrder = props.layoutOrder,
	})
end

return StorybookTreeView

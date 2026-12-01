local Charm = require("@pkg/Charm")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Sift = require("@pkg/Sift")
local Storyteller = require("@pkg/Storyteller")
local TreeView = require("@root/TreeView")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PinnedInstanceStore = require("@root/Storybook/PinnedInstanceStore")
local copyTreeNodeState = require("@root/TreeView/copyTreeNodeState")
local createTreeNodeForStoryModule = require("@root/Storybook/createTreeNodeForStoryModule")
local createTreeNodesForStorybook = require("@root/Storybook/createTreeNodesForStorybook")
local doesTreeNodeMatchSearch = require("@root/Storybook/doesTreeNodeMatchSearch")
local findTreeNodeFromPath = require("@root/TreeView/findTreeNodeFromPath")
local useLastOpenedStory = require("@root/Storybook/useLastOpenedStory")
local usePrevious = require("@root/Common/usePrevious")

type TreeNodeStore = TreeView.TreeNodeStore
type LoadedStorybook = Storyteller.LoadedStorybook
type UnavailableStorybook = Storyteller.UnavailableStorybook
type LoadedStory<T> = Storyteller.LoadedStory<T>

local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useRef = React.useRef
local useSignalState = ReactCharm.useSignalState
local useStorybooks = Storyteller.useStorybooks
local useOrphanedStoryModules = Storyteller.useOrphanedStoryModules

-- The nodes a refresh removed, by Instance. Each node built to replace one
-- takes its expanded and selected state.
type PreviousNodes = { [Instance]: TreeNodeStore }

export type Props = {
	searchTerm: string?,
	layoutOrder: number?,
}

local function StorybookTreeView(props: Props)
	local flipbookStore = FlipbookStoreContext.use()
	local storybookByNodeId = useRef<<{ [string]: LoadedStorybook }>>({})
	local unavailableStorybookByNodeId = useRef<<{ [string]: UnavailableStorybook }>>({})
	local lastOpenedStory, setLastOpenedStory = useLastOpenedStory()
	local storybooks = useStorybooks()
	local orphanedStoryModules = useOrphanedStoryModules()
	local nodesByInstance = useRef<<{ [Instance]: TreeNodeStore }>>({})

	local pinnedInstanceStore = useSignalState(PinnedInstanceStore.get)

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

	-- There can be pinned paths that were never apart of the current DataModel,
	-- so only add the "Pinned" root if there are children to show
	useEffect(function()
		pinned.setIsVisible(#pinnedChildren > 0)
	end, { pinnedChildren } :: { unknown })

	-- This handles automatically moving a node under the Pinned node once the
	-- node's instance becomes pinned
	useEffect(
		function()
			if pinnedNodes ~= prevPinnedNodes then
				-- Put any previously pinned nodes back to the root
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

	local function addAvailableStorybookNodes(previousNodes: PreviousNodes)
		for _, storybook in storybooks.available do
			if nodesByInstance.current[storybook.source] then
				continue
			end

			local node = createTreeNodesForStorybook(storybook)

			local previousNode = previousNodes[storybook.source]
			if previousNode then
				copyTreeNodeState(previousNode, node)
			end

			nodesByInstance.current[storybook.source] = node
			storybookByNodeId.current[node.id] = storybook

			if pinnedInstanceStore.isPinned(storybook.source) then
				node.setIsPinned(true)
				node.parentTo(pinned)
			else
				node.parentTo(rootNode)
			end
		end
	end

	local function addUnavailableStorybookNodes(previousNodes: PreviousNodes)
		for _, unavailableStorybook in storybooks.unavailable do
			local source = unavailableStorybook.storybook.source

			if nodesByInstance.current[source] then
				continue
			end

			local node = TreeView.createTreeNodeStore()
			node.setName(unavailableStorybook.storybook.name)
			node.setIcon(TreeView.TreeNodeIcon.Alert)

			local previousNode = previousNodes[source]
			if previousNode then
				copyTreeNodeState(previousNode, node)
			end

			node.parentTo(unavailableStorybooks)

			nodesByInstance.current[source] = node
			unavailableStorybookByNodeId.current[node.id] = unavailableStorybook
		end
	end

	local function addOrphanedStoryNodes(previousNodes: PreviousNodes)
		for _, orphan in orphanedStoryModules do
			if nodesByInstance.current[orphan] then
				continue
			end

			local node = createTreeNodeForStoryModule(orphan)

			local previousNode = previousNodes[orphan]
			if previousNode then
				copyTreeNodeState(previousNode, node)
			end

			node.parentTo(unknownStories)
			nodesByInstance.current[orphan] = node
		end
	end

	-- Convert available storybooks into nodes
	useEffect(
		function()
			addAvailableStorybookNodes({})
		end,
		{
			storybooks.available,
			pinnedInstanceStore.isPinned,
			pinned,
			rootNode,
		} :: { unknown }
	)

	-- Convert unavailable storybooks into nodes
	useEffect(function()
		unavailableStorybooks.setIsVisible(#storybooks.unavailable > 0)
		addUnavailableStorybookNodes({})
	end, { storybooks.unavailable, unavailableStorybooks })

	-- Convert orphaned stories into nodes
	useEffect(function()
		unknownStories.setIsVisible(#orphanedStoryModules > 0)
		addOrphanedStoryNodes({})
	end, { orphanedStoryModules, unknownStories } :: { unknown })

	-- Handle the removal of any nodes when instances get removed
	useEffect(function()
		local instances: { Instance } = Sift.List.join(
			Sift.List.map(storybooks.available, function(storybook)
				return storybook.source
			end),
			Sift.List.map(storybooks.unavailable, function(unavailableStorybook)
				return unavailableStorybook.storybook.source
			end),
			orphanedStoryModules
		)

		for instance, node in nodesByInstance.current do
			if not table.find(instances, instance) then
				node.parentTo(nil)
				nodesByInstance.current[instance] = nil
			end
		end
	end, { storybooks.available, storybooks.unavailable, orphanedStoryModules } :: { unknown })

	--[[
		The effects above build a Storybook's nodes once and keep them while
		Storyteller still reports the Storybook. Renaming, adding, or removing a
		Story inside it leaves those nodes as they were, so a refresh removes
		the nodes it asks for and builds them again from what Storyteller
		reports now.

		The removal and the rebuild happen in one batch, so the selected node
		is replaced by its rebuilt copy in a single change. The selection
		effect below then sees the same Instance and leaves the open Story
		alone.
	]]
	useEffect(
		function()
			return Charm.subscribe(flipbookStore.getStorybookRefresh, function(refresh)
				if refresh == nil then
					return
				end

				local previousNodes: PreviousNodes = {}
				for instance, node in nodesByInstance.current do
					if refresh.storybookModule == nil or refresh.storybookModule == instance then
						previousNodes[instance] = node
					end
				end

				Charm.batch(function()
					for instance, node in previousNodes do
						node.parentTo(nil)
						nodesByInstance.current[instance] = nil
						storybookByNodeId.current[node.id] = nil
						unavailableStorybookByNodeId.current[node.id] = nil
					end

					addAvailableStorybookNodes(previousNodes)
					addUnavailableStorybookNodes(previousNodes)
					addOrphanedStoryNodes(previousNodes)
				end)
			end)
		end,
		{
			flipbookStore,
			storybooks,
			orphanedStoryModules,
			pinnedInstanceStore.isPinned,
			pinned,
			rootNode,
			unavailableStorybooks,
			unknownStories,
		} :: { unknown }
	)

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
				node.activate()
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
				local instance = if selectedNode then selectedNode.getInstance() else nil
				local prevInstance = if prevSelectedNode then prevSelectedNode.getInstance() else nil

				-- A refresh swaps the selected node for a rebuilt one with the
				-- same Instance, and that Story is already open.
				if instance ~= nil and instance == prevInstance then
					return
				end

				if selectedNode == nil then
					flipbookStore.openStory(nil, nil)
					return
				end

				local icon = selectedNode.getIcon()

				if icon == TreeView.TreeNodeIcon.Story and instance and instance:IsA("ModuleScript") then
					local storybookNode = selectedNode.findFirstAncestor(function(ancestor)
						return ancestor.getIcon() == TreeView.TreeNodeIcon.Storybook
					end)

					local storybook = if storybookNode then storybookByNodeId.current[storybookNode.id] else nil

					flipbookStore.openStory(instance, storybook)
					setLastOpenedStory(instance)
				elseif icon == TreeView.TreeNodeIcon.Alert then
					local unavailableStorybook = unavailableStorybookByNodeId.current[selectedNode.id]
					if unavailableStorybook then
						flipbookStore.showUnavailableStorybook(unavailableStorybook)
					end
				end
			end
		end,
		{
			flipbookStore,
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

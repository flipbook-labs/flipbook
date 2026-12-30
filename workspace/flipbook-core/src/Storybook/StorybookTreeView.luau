local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Sift = require("@pkg/Sift")
local Storyteller = require("@pkg/Storyteller")
local TreeView = require("@root/TreeView")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PinnedInstanceStore = require("@root/Storybook/PinnedInstanceStore")
local QuickstartStore = require("@root/Quickstart/QuickstartStore")
local QuickstartTypes = require("@root/Quickstart/types")
local createTreeNodeForStoryModule = require("@root/Storybook/createTreeNodeForStoryModule")
local createTreeNodesForStorybook = require("@root/Storybook/createTreeNodesForStorybook")
local doesTreeNodeMatchSearch = require("@root/Storybook/doesTreeNodeMatchSearch")
local findTreeNodeFromPath = require("@root/TreeView/findTreeNodeFromPath")
local quickstartStories = require("@root/Quickstart/quickstartStories")
local syncStoryNodes = require("@root/Storybook/syncStoryNodes")
local useLastOpenedStory = require("@root/Storybook/useLastOpenedStory")
local usePrevious = require("@root/Common/usePrevious")

local AppMode = FlipbookRuntime.AppMode
local watchStoryRoots = FlipbookStoryteller.watchStoryRoots

type TreeNodeStore = TreeView.TreeNodeStore
type LoadedStorybook = Storyteller.LoadedStorybook
type UnavailableStorybook = Storyteller.UnavailableStorybook
type LoadedStory<T> = Storyteller.LoadedStory<T>
type VirtualStoryDefinition = QuickstartTypes.VirtualStoryDefinition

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
	local storybookByNodeId = useRef<<{ [string]: LoadedStorybook }>>({})
	local unavailableStorybookByNodeId = useRef<<{ [string]: UnavailableStorybook }>>({})
	local virtualStoryByNodeId = useRef<<{ [string]: VirtualStoryDefinition }>>({})
	local nodeByVirtualStoryId = useRef<<{ [string]: TreeNodeStore }>>({})
	local lastOpenedStory, setLastOpenedStory = useLastOpenedStory()
	local storybooks = useStorybooks()
	local orphanedStoryModules = useOrphanedStoryModules()
	local nodesByInstance = useRef<<{ [Instance]: TreeNodeStore }>>({})
	local stopWatchingByInstance = useRef<<{ [Instance]: () -> () }>>({})

	local pinnedInstanceStore = useSignalState(PinnedInstanceStore.get)
	local quickstartStore = useSignalState(QuickstartStore.get)
	local isQuickstartDismissed = useSignalState(quickstartStore.getIsDismissed)
	local isQuickstartLoading = useSignalState(quickstartStore.getIsLoading)
	local selectedVirtualStory = useSignalState(flipbookStore.story.getSelectedVirtualStory)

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

	local quickstartNode = useMemo(function()
		local node = TreeView.createTreeNodeStore()
		node.setName("Quickstart")
		node.setIcon(TreeView.TreeNodeIcon.Storybook)
		node.setIsExpanded(true)
		node.setIsVisible(true)
		node.parentTo(rootNode)

		for _, virtualStory in quickstartStories.list do
			local storyNode = TreeView.createTreeNodeStore()
			storyNode.setName(virtualStory.name)
			storyNode.setIcon(TreeView.TreeNodeIcon.Story)
			storyNode.parentTo(node)

			virtualStoryByNodeId.current[storyNode.id] = virtualStory
			nodeByVirtualStoryId.current[virtualStory.id] = storyNode
		end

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

	-- Convert available storybooks into nodes
	useEffect(
		function()
			for _, storybook in storybooks.available do
				if nodesByInstance.current[storybook.source] then
					continue
				end

				local node = createTreeNodesForStorybook(storybook)

				nodesByInstance.current[storybook.source] = node
				storybookByNodeId.current[node.id] = storybook
				-- The Storybook's rows are built once here. Watching its story
				-- roots keeps them current as Stories are added, removed, or renamed.
				stopWatchingByInstance.current[storybook.source] = watchStoryRoots(storybook, function()
					syncStoryNodes(node, storybook)
				end)

				if pinnedInstanceStore.isPinned(storybook.source) then
					node.setIsPinned(true)
					node.parentTo(pinned)
				else
					node.parentTo(rootNode)
				end
			end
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

		for _, unavailableStorybook in storybooks.unavailable do
			local source = unavailableStorybook.storybook.source

			if nodesByInstance.current[source] then
				continue
			end

			local node = TreeView.createTreeNodeStore()
			node.setName(unavailableStorybook.storybook.name)
			node.setIcon(TreeView.TreeNodeIcon.Alert)
			node.parentTo(unavailableStorybooks)

			nodesByInstance.current[source] = node
			unavailableStorybookByNodeId.current[node.id] = unavailableStorybook
		end
	end, { storybooks.unavailable, unavailableStorybooks })

	-- Convert orphaned stories into nodes
	useEffect(function()
		unknownStories.setIsVisible(#orphanedStoryModules > 0)

		for _, orphan in orphanedStoryModules do
			if nodesByInstance.current[orphan] then
				continue
			end

			local node = createTreeNodeForStoryModule(orphan)

			node.parentTo(unknownStories)
			nodesByInstance.current[orphan] = node
		end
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

				local stopWatching = stopWatchingByInstance.current[instance]
				if stopWatching then
					stopWatching()
					stopWatchingByInstance.current[instance] = nil
				end
			end
		end
	end, { storybooks.available, storybooks.unavailable, orphanedStoryModules } :: { unknown })

	useEffect(function()
		return function()
			for _, stopWatching in stopWatchingByInstance.current do
				stopWatching()
			end
			table.clear(stopWatchingByInstance.current)
		end
	end, {})

	useEffect(function()
		quickstartNode.setIsVisible(not isQuickstartDismissed)
	end, { quickstartNode, isQuickstartDismissed } :: { unknown })

	useEffect(
		function()
			quickstartNode.setContextActions({
				{
					id = "dismiss-quickstart",
					text = "Dismiss Quickstart",
					onActivated = function()
						quickstartStore.dismiss()
						if flipbookStore.story.getSelectedVirtualStory() ~= nil then
							for _, selected in rootNode.getSelectedDescendants() do
								selected.setIsSelected(false)
							end
							flipbookStore.openStory(nil, nil)
						end
					end,
				},
			})
		end,
		{
			quickstartNode,
			quickstartStore,
			flipbookStore,
			rootNode,
		} :: { unknown }
	)

	useEffect(function()
		if selectedVirtualStory == nil then
			return
		end

		local targetNode = nodeByVirtualStoryId.current[selectedVirtualStory.story.id]
		if targetNode ~= nil then
			if not targetNode.getIsSelected() then
				for _, selected in rootNode.getSelectedDescendants() do
					if selected ~= targetNode then
						selected.setIsSelected(false)
					end
				end
				targetNode.setIsSelected(true)
			end
			targetNode.expandUp()
		end
	end, { selectedVirtualStory, rootNode } :: { unknown })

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
				return
			end

			local isEmptyPlace = #storybooks.available == 0
				and #storybooks.unavailable == 0
				and #orphanedStoryModules == 0

			if
				flipbookStore.story.getMode() == AppMode.PluginWidget
				and isEmptyPlace
				and not isQuickstartLoading
				and not isQuickstartDismissed
				and storyPath == nil
				and lastOpenedStory == nil
			then
				local firstQuickstartNode = nodeByVirtualStoryId.current[quickstartStories.getFirst().id]
				if firstQuickstartNode ~= nil then
					wasInitialStoryOpened.current = true
					if not firstQuickstartNode.getIsSelected() then
						firstQuickstartNode.activate()
					end
					firstQuickstartNode.expandUp()
				end
			end
		end,
		{
			flipbookStore,
			lastOpenedStory,
			rootNode,
			storybooks.available,
			storybooks.unavailable,
			orphanedStoryModules,
			isQuickstartLoading,
			isQuickstartDismissed,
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

				local virtualStory = virtualStoryByNodeId.current[selectedNode.id]
				if virtualStory ~= nil then
					flipbookStore.openVirtualStory(virtualStory)
					return
				end

				local icon = selectedNode.getIcon()
				local instance = selectedNode.getInstance()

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

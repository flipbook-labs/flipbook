local Charm = require("@pkg/Charm")
local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Sift = require("@pkg/Sift")
local Storyteller = require("@pkg/Storyteller")
local TreeView = require("@root/TreeView")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local PinnedInstanceStore = require("@root/Storybook/PinnedInstanceStore")
local createStoryModuleRecordsStore = require("@root/Storybook/createStoryModuleRecordsStore")
local createTreeNodeForStoryModule = require("@root/Storybook/createTreeNodeForStoryModule")
local createTreeNodesForStorybook = require("@root/Storybook/createTreeNodesForStorybook")
local doesTreeNodeMatchSearch = require("@root/Storybook/doesTreeNodeMatchSearch")
local findTreeNodeFromPath = require("@root/TreeView/findTreeNodeFromPath")
local syncStoryNodes = require("@root/Storybook/syncStoryNodes")
local useLastOpenedStory = require("@root/Storybook/useLastOpenedStory")
local usePrevious = require("@root/Common/usePrevious")

local createLoadedStorybook = FlipbookStoryteller.createLoadedStorybook
local watchStoryRoots = FlipbookStoryteller.watchStoryRoots

type LastOpenedStory = useLastOpenedStory.LastOpenedStory
type TreeNodeStore = TreeView.TreeNodeStore
type LoadedStorybook = Storyteller.LoadedStorybook
type UnavailableStorybook = Storyteller.UnavailableStorybook
type StoryModuleRecord = Storyteller.StoryModuleRecord
type StoryRequest = Storyteller.StoryRequest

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

local function getRecordSignature(record: StoryModuleRecord): string
	local parts: { string } = {}
	if record.status == "Loaded" then
		table.insert(parts, record.name)
		for _, story in record.stories do
			table.insert(parts, story.id)
			table.insert(parts, story.name)
		end
	else
		table.insert(parts, record.problem)
	end
	return table.concat(parts, "\0")
end

local function getSelectedStoryNode(node: TreeNodeStore): TreeNodeStore?
	if node.getIsSelected() then
		return node
	end
	return node.findFirstDescendant(function(descendant)
		return descendant.getIsSelected()
	end)
end

local function getSelectedStoryNodeForModule(node: TreeNodeStore, storyModule: ModuleScript): TreeNodeStore?
	if node.getIsSelected() and node.getInstance() == storyModule then
		return node
	end
	for _, child in node.getChildren() do
		if child.getInstance() == storyModule and child.getIsSelected() then
			return child
		end
	end
	return nil
end

local function findStoryNode(node: TreeNodeStore, storyId: string?, record: StoryModuleRecord?): TreeNodeStore?
	if node.getIcon() == TreeView.TreeNodeIcon.Story then
		if storyId ~= nil and node.getStoryId() == nil and (record == nil or record.status ~= "Unavailable") then
			return nil
		end
		return node
	end

	local storyModule = node.getInstance()
	if not storyModule then
		return nil
	end

	local firstStoryNode: TreeNodeStore?
	for _, child in node.getChildren() do
		if child.getInstance() == storyModule and child.getIcon() == TreeView.TreeNodeIcon.Story then
			firstStoryNode = firstStoryNode or child
			if storyId ~= nil and child.getStoryId() == storyId then
				return child
			end
		end
	end
	-- A persisted ID can become stale after a Story is renamed or removed.
	-- Keep the module selectable by falling back to its first current Story.
	return firstStoryNode
end

local function indexStoryModuleNodes(
	root: TreeNodeStore,
	storyModules: { ModuleScript }
): { [ModuleScript]: TreeNodeStore }
	local expectedModules: { [ModuleScript]: boolean } = {}
	for _, storyModule in storyModules do
		expectedModules[storyModule] = true
	end

	local nodes = {}
	for _, node in root.getDescendants() do
		local instance = node.getInstance()
		if instance and instance:IsA("ModuleScript") and expectedModules[instance] then
			local parent = node.getParent()
			if not parent or parent.getInstance() ~= instance then
				nodes[instance] = node
			end
		end
	end
	return nodes
end

local function getStorybookTreeSignature(storybook: LoadedStorybook, storyModules: { ModuleScript }): { unknown }
	local parts: { unknown } = { storybook.name }
	for _, storyRoot in storybook.storyRoots do
		table.insert(parts, storyRoot)
		table.insert(parts, storyRoot.Name)
	end
	for _, storyModule in storyModules do
		table.insert(parts, storyModule)
		table.insert(parts, storyModule.Name)
		local ancestor = storyModule.Parent
		while ancestor do
			table.insert(parts, ancestor)
			table.insert(parts, ancestor.Name)
			if table.find(storybook.storyRoots, ancestor) then
				break
			end
			ancestor = ancestor.Parent
		end
	end
	return parts
end

local function areSameStorybookTreeSignatures(previous: { unknown }?, current: { unknown }): boolean
	if not previous or #previous ~= #current then
		return false
	end
	for index, value in previous do
		if value ~= current[index] then
			return false
		end
	end
	return true
end

local function findStoryModuleNode(root: TreeNodeStore, storyModule: ModuleScript): TreeNodeStore?
	return root.findFirstDescendant(function(descendant)
		if descendant.getInstance() ~= storyModule then
			return false
		end
		local parent = descendant.getParent()
		return not parent or parent.getInstance() ~= storyModule
	end)
end

local function StorybookTreeView(props: Props)
	local flipbookStore = FlipbookStoreContext.use()
	local storybookByNodeId = useRef<<{ [string]: LoadedStorybook }>>({})
	local unavailableStorybookByNodeId = useRef<<{ [string]: UnavailableStorybook }>>({})
	local recordSignaturesByStorybookSource = useRef<<{ [Instance]: { [ModuleScript]: string } }>>({})
	local storyModuleNodesByStorybookSource = useRef<<{ [Instance]: { [ModuleScript]: TreeNodeStore } }>>({})
	local storybookTreeSignaturesBySource = useRef<<{ [Instance]: { unknown } }>>({})
	local lastOpenedStory, setLastOpenedStory = useLastOpenedStory()
	local storybooks = useStorybooks()
	local orphanedStoryModules = useOrphanedStoryModules()
	local nodesByInstance = useRef<<{ [Instance]: TreeNodeStore }>>({})
	local stopWatchingByInstance = useRef<<{ [Instance]: () -> () }>>({})
	local orphanedStorybook = useMemo(createLoadedStorybook, {})

	local stopWatching = useCallback(function(instance: Instance)
		local cleanup = stopWatchingByInstance.current[instance]
		if cleanup then
			cleanup()
			stopWatchingByInstance.current[instance] = nil
		end
	end, {})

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

	local getExpandedStorybookSources = useMemo(function()
		return Charm.computed(function(): { [Instance]: boolean }
			local sources = {}
			for _, node in rootNode.getDescendants() do
				if node.getIcon() == TreeView.TreeNodeIcon.Storybook and node.getIsExpanded() then
					local source = node.getInstance()
					if source then
						sources[source] = true
					end
				end
			end
			return sources
		end)
	end, { rootNode })
	-- The store's priorities read Charm state, so the last opened Story is
	-- copied into a signal for them.
	local lastOpenedStorySignal = useMemo(function()
		local get, set = Charm.signal<<LastOpenedStory?>>(nil)
		return {
			get = get,
			set = set,
		}
	end, {})
	useEffect(function()
		lastOpenedStorySignal.set(lastOpenedStory)
	end, { lastOpenedStorySignal, lastOpenedStory } :: { unknown })

	-- Stories in an expanded Storybook or an expanded Unknown Stories folder, and
	-- the last opened Story, load ahead of the rest because someone is about to
	-- look at them.
	local storyModuleRecordsStore = useMemo(
		function()
			return createStoryModuleRecordsStore({
				orphanedStorybook = orphanedStorybook,
				isInteractive = function(request: StoryRequest): boolean
					local lastOpened = lastOpenedStorySignal.get()
					if
						lastOpened
						and request.storyModule == lastOpened.storyModule
						and (
							lastOpened.storybookSource == nil
							or request.storybook.source == lastOpened.storybookSource
						)
					then
						return true
					end
					if request.storybook == orphanedStorybook then
						return unknownStories.getIsExpanded()
					end
					return getExpandedStorybookSources()[request.storybook.source] == true
				end,
			})
		end,
		{
			getExpandedStorybookSources,
			lastOpenedStorySignal,
			orphanedStorybook,
			unknownStories,
		} :: { unknown }
	)
	useEffect(function()
		storyModuleRecordsStore.start()
		return storyModuleRecordsStore.releaseAll
	end, { storyModuleRecordsStore })
	local storyRequests = useSignalState(storyModuleRecordsStore.getRequests, { storyModuleRecordsStore })
	local storyModuleRecords = useSignalState(storyModuleRecordsStore.getRecords, { storyModuleRecordsStore })
	local storyModuleRecordsRef = useRef(storyModuleRecords)
	storyModuleRecordsRef.current = storyModuleRecords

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
				local storyModules = Storyteller.findStoryModulesForStorybook(storybook)
				local treeSignature = getStorybookTreeSignature(storybook, storyModules)
				local previousNode = nodesByInstance.current[storybook.source]
				if
					previousNode
					and areSameStorybookTreeSignatures(
						storybookTreeSignaturesBySource.current[storybook.source],
						treeSignature
					)
				then
					storybookByNodeId.current[previousNode.id] = storybook
					continue
				end

				local wasExpanded = if previousNode then previousNode.getIsExpanded() else false
				local previousSelection = if previousNode then getSelectedStoryNode(previousNode) else nil
				if previousNode then
					stopWatching(storybook.source)
					storybookByNodeId.current[previousNode.id] = nil
					unavailableStorybookByNodeId.current[previousNode.id] = nil
					previousNode.parentTo(nil)
				end

				local node = createTreeNodesForStorybook(storybook, storyModuleRecords)
				node.setIsExpanded(wasExpanded)
				nodesByInstance.current[storybook.source] = node
				storybookTreeSignaturesBySource.current[storybook.source] = treeSignature
				storybookByNodeId.current[node.id] = storybook
				local storyModuleNodes = indexStoryModuleNodes(node, storyModules)
				local recordSignatures = {}
				for storyModule in storyModuleNodes do
					local recordsForStorybook = storyModuleRecords[storybook.source]
					local record = if recordsForStorybook then recordsForStorybook[storyModule] else nil
					if record then
						recordSignatures[storyModule] = getRecordSignature(record)
					end
				end
				storyModuleNodesByStorybookSource.current[storybook.source] = storyModuleNodes
				recordSignaturesByStorybookSource.current[storybook.source] = recordSignatures

				--[[
					`useStorybooks` does not fire when Story modules are added to,
					removed from, or renamed inside existing story roots. Watching
					the roots syncs rows in place, updates the cached tree and
					module indexes before refreshing `storyModuleRecordsStore` (so
					the updated `storyRequests` does not trigger a full Storybook
					rebuild), and lets the records store request new modules and
					release gone ones.
				]]
				stopWatchingByInstance.current[storybook.source] = watchStoryRoots(storybook, function()
					local currentStorybook = storybookByNodeId.current[node.id] or storybook
					local currentRecords = storyModuleRecordsRef.current
					local previousModuleNodes = storyModuleNodesByStorybookSource.current[currentStorybook.source] or {}
					local previousSignatures = recordSignaturesByStorybookSource.current[currentStorybook.source] or {}

					syncStoryNodes(node, currentStorybook, currentRecords)

					local updatedStoryModules = Storyteller.findStoryModulesForStorybook(currentStorybook)
					storybookTreeSignaturesBySource.current[currentStorybook.source] =
						getStorybookTreeSignature(currentStorybook, updatedStoryModules)
					local updatedModuleNodes = indexStoryModuleNodes(node, updatedStoryModules)
					local updatedSignatures: { [ModuleScript]: string } = {}
					local recordsForStorybook = currentRecords[currentStorybook.source]
					for storyModule, moduleNode in updatedModuleNodes do
						if previousModuleNodes[storyModule] == moduleNode then
							updatedSignatures[storyModule] = previousSignatures[storyModule]
						else
							local record = if recordsForStorybook then recordsForStorybook[storyModule] else nil
							if record then
								updatedSignatures[storyModule] = getRecordSignature(record)
							end
						end
					end
					storyModuleNodesByStorybookSource.current[currentStorybook.source] = updatedModuleNodes
					recordSignaturesByStorybookSource.current[currentStorybook.source] = updatedSignatures
					storyModuleRecordsStore.refresh()
				end)

				if pinnedInstanceStore.isPinned(storybook.source) then
					node.setIsPinned(true)
					node.parentTo(pinned)
				else
					node.parentTo(rootNode)
				end

				if previousSelection then
					local storyModule = previousSelection.getInstance()
					local storyId = previousSelection.getStoryId()
					if storyModule and storyModule:IsA("ModuleScript") then
						local nextStoryModuleNode = storyModuleNodes[storyModule]
						local recordsForStorybook = storyModuleRecords[storybook.source]
						local record = if recordsForStorybook then recordsForStorybook[storyModule] else nil
						local nextSelection = if nextStoryModuleNode
							then findStoryNode(nextStoryModuleNode, storyId, record)
							else nil
						if nextSelection then
							nextSelection.setIsSelected(true)
							nextSelection.expandUp()
						end
					end
				end
			end
		end,
		{
			storybooks.available,
			storyRequests,
			storyModuleRecordsStore,
			stopWatching,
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
			local previousNode = nodesByInstance.current[source]
			local previousSelection = if previousNode then getSelectedStoryNode(previousNode) else nil
			if previousNode then
				if unavailableStorybookByNodeId.current[previousNode.id] then
					previousNode.setName(unavailableStorybook.storybook.name)
					unavailableStorybookByNodeId.current[previousNode.id] = unavailableStorybook
					continue
				end

				stopWatching(source)
				storybookByNodeId.current[previousNode.id] = nil
				previousNode.parentTo(nil)
				storyModuleNodesByStorybookSource.current[source] = nil
				recordSignaturesByStorybookSource.current[source] = nil
				storybookTreeSignaturesBySource.current[source] = nil
			end

			local node = TreeView.createTreeNodeStore()
			node.setName(unavailableStorybook.storybook.name)
			node.setIcon(TreeView.TreeNodeIcon.Alert)
			node.parentTo(unavailableStorybooks)

			nodesByInstance.current[source] = node
			unavailableStorybookByNodeId.current[node.id] = unavailableStorybook
			if previousSelection then
				node.setIsSelected(true)
				node.expandUp()
			end
		end
	end, { storybooks.unavailable, stopWatching, unavailableStorybooks } :: { unknown })

	-- Convert orphaned stories into nodes
	useEffect(
		function()
			unknownStories.setIsVisible(#orphanedStoryModules > 0)
			local source = orphanedStorybook.source
			local storyModuleNodes = storyModuleNodesByStorybookSource.current[source] or {}
			local recordSignatures = recordSignaturesByStorybookSource.current[source] or {}

			for _, orphan in orphanedStoryModules do
				if nodesByInstance.current[orphan] then
					continue
				end

				local recordsForStorybook = storyModuleRecords[source]
				local record = if recordsForStorybook then recordsForStorybook[orphan] else nil
				local node = createTreeNodeForStoryModule(orphan, record)
				node.parentTo(unknownStories)
				nodesByInstance.current[orphan] = node
				storyModuleNodes[orphan] = node
				if record then
					recordSignatures[orphan] = getRecordSignature(record)
				end
			end
			storyModuleNodesByStorybookSource.current[source] = storyModuleNodes
			recordSignaturesByStorybookSource.current[source] = recordSignatures
		end,
		{
			orphanedStoryModules,
			orphanedStorybook,
			storyRequests,
			unknownStories,
		} :: { unknown }
	)

	-- Replace only the affected module node as records arrive. Rebuilding an
	-- entire storybook for every background publication makes large storybooks
	-- progressively more expensive to discover.
	useEffect(function()
		for _, request in storyRequests do
			local source = request.storybook.source
			local recordsForStorybook = storyModuleRecords[source]
			local record = if recordsForStorybook then recordsForStorybook[request.storyModule] else nil
			if not record then
				continue
			end

			local storyModuleNodes = storyModuleNodesByStorybookSource.current[source]
			local previousNode = if storyModuleNodes then storyModuleNodes[request.storyModule] else nil
			if not previousNode then
				continue
			end

			local signature = getRecordSignature(record)
			local recordSignatures = recordSignaturesByStorybookSource.current[source]
			if recordSignatures and recordSignatures[request.storyModule] == signature then
				continue
			end

			local parent = previousNode.getParent()
			if not parent then
				continue
			end

			local previousSelection = getSelectedStoryNodeForModule(previousNode, request.storyModule)
			local storyId = if previousSelection then previousSelection.getStoryId() else nil
			local nextNode = createTreeNodeForStoryModule(request.storyModule, record)
			nextNode.setIsExpanded(previousNode.getIsExpanded())
			local nextSelection = if previousSelection then findStoryNode(nextNode, storyId, record) else nil

			Charm.batch(function()
				for _, child in previousNode.getChildren() do
					if child.getInstance() ~= request.storyModule then
						child.parentTo(nextNode)
					end
				end
				nextNode.parentTo(parent)
				previousNode.parentTo(nil)
				if nextSelection then
					nextSelection.setIsSelected(true)
					nextSelection.expandUp()
				end
			end)

			storyModuleNodes[request.storyModule] = nextNode
			local nextRecordSignatures = recordSignatures or {}
			if nextRecordSignatures ~= recordSignatures then
				recordSignaturesByStorybookSource.current[source] = nextRecordSignatures
			end
			nextRecordSignatures[request.storyModule] = signature
			if request.storybook == orphanedStorybook then
				nodesByInstance.current[request.storyModule] = nextNode
			end
		end
	end, { orphanedStorybook, storyRequests, storyModuleRecords } :: { unknown })

	-- Handle the removal of any nodes when instances get removed
	useEffect(
		function()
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
					stopWatching(instance)
					node.parentTo(nil)
					storybookByNodeId.current[node.id] = nil
					unavailableStorybookByNodeId.current[node.id] = nil
					nodesByInstance.current[instance] = nil
					storyModuleNodesByStorybookSource.current[instance] = nil
					recordSignaturesByStorybookSource.current[instance] = nil
					storybookTreeSignaturesBySource.current[instance] = nil
					if instance:IsA("ModuleScript") then
						local orphanedNodes = storyModuleNodesByStorybookSource.current[orphanedStorybook.source]
						local orphanedSignatures = recordSignaturesByStorybookSource.current[orphanedStorybook.source]
						if orphanedNodes then
							orphanedNodes[instance] = nil
						end
						if orphanedSignatures then
							orphanedSignatures[instance] = nil
						end
					end
				end
			end
		end,
		{
			storybooks.available,
			storybooks.unavailable,
			orphanedStoryModules,
			orphanedStorybook,
			stopWatching,
		} :: { unknown }
	)

	useEffect(function()
		return function()
			for _, cleanup in stopWatchingByInstance.current do
				cleanup()
			end
			table.clear(stopWatchingByInstance.current)
		end
	end, {})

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
			local node: TreeNodeStore?
			if storyPath then
				local pathNode = findTreeNodeFromPath(rootNode, storyPath)
				node = if pathNode then findStoryNode(pathNode, nil) else nil
			elseif lastOpenedStory then
				local storyModuleNode: TreeNodeStore?
				local storybookSource: ModuleScript? = lastOpenedStory.storybookSource
				if storybookSource then
					local nodesForStorybook = storyModuleNodesByStorybookSource.current[storybookSource]
					storyModuleNode = if nodesForStorybook then nodesForStorybook[lastOpenedStory.storyModule] else nil
				else
					storyModuleNode = nodesByInstance.current[lastOpenedStory.storyModule]
						or findStoryModuleNode(rootNode, lastOpenedStory.storyModule)
					if storyModuleNode then
						local storybookNode = storyModuleNode.findFirstAncestor(function(ancestor)
							return ancestor.getIcon() == TreeView.TreeNodeIcon.Storybook
						end)
						local storybookInstance = if storybookNode then storybookNode.getInstance() else nil
						storybookSource = if storybookInstance and storybookInstance:IsA("ModuleScript")
							then storybookInstance
							else orphanedStorybook.source
					end
				end
				local recordsForStorybook = if storybookSource then storyModuleRecords[storybookSource] else nil
				local record = if recordsForStorybook then recordsForStorybook[lastOpenedStory.storyModule] else nil
				node = if storyModuleNode then findStoryNode(storyModuleNode, lastOpenedStory.storyId, record) else nil
			end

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
			orphanedStorybook,
			rootNode,
			storyModuleRecords,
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

					local storybook = if storybookNode then storybookByNodeId.current[storybookNode.id] else nil
					local storyId = selectedNode.getStoryId()

					flipbookStore.openStory(instance, storybook, storyId)
					setLastOpenedStory(instance, if storybook then storybook.source else nil, storyId)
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

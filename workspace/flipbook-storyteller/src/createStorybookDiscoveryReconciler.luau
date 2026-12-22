local Storyteller = require("@pkg/Storyteller")

local types = require("@root/types")
local watchStoryRoots = require("@root/watchStoryRoots")

type DiscoveryCallbacks = types.DiscoveryCallbacks
type DiscoverySnapshot = types.DiscoverySnapshot
type LoadedStorybook = Storyteller.LoadedStorybook
type StorybookDiscoveryReconciler = types.StorybookDiscoveryReconciler
type UnavailableStorybook = Storyteller.UnavailableStorybook

local function areStoryRootsEqual(a: { Instance }, b: { Instance }): boolean
	if #a ~= #b then
		return false
	end
	for index, root in a do
		if b[index] ~= root then
			return false
		end
	end
	return true
end

--[[
	Reconciles Storyteller's discovered available storybooks, unavailable
	storybooks, and orphaned story modules against a consumer's callbacks,
	managing story root watchers as storybooks appear, update, or disappear.
]]
local function createStorybookDiscoveryReconciler(callbacks: DiscoveryCallbacks): StorybookDiscoveryReconciler
	local availableBySource: { [Instance]: LoadedStorybook } = {}
	local unavailableBySource: { [Instance]: UnavailableStorybook } = {}
	local orphansByModule: { [ModuleScript]: boolean } = {}
	local stopWatchingBySource: { [Instance]: () -> () } = {}

	local function stopWatching(source: Instance)
		local stop = stopWatchingBySource[source]
		if stop then
			stop()
			stopWatchingBySource[source] = nil
		end
	end

	local function startWatching(storybook: LoadedStorybook)
		stopWatching(storybook.source)
		stopWatchingBySource[storybook.source] = watchStoryRoots(storybook, function()
			local current = availableBySource[storybook.source]
			if current then
				callbacks.onAvailableUpdated(current)
			end
		end)
	end

	local function reconcile(snapshot: DiscoverySnapshot)
		local liveAvailable: { [Instance]: LoadedStorybook } = {}
		for _, storybook in snapshot.available do
			liveAvailable[storybook.source] = storybook
		end

		local liveUnavailable: { [Instance]: UnavailableStorybook } = {}
		for _, unavailable in snapshot.unavailable do
			liveUnavailable[unavailable.storybook.source] = unavailable
		end

		local liveOrphans: { [ModuleScript]: boolean } = {}
		for _, orphan in snapshot.orphanedStories do
			liveOrphans[orphan] = true
		end

		-- Process removals before additions so a storybook transitioning
		-- between available and unavailable clears its old state first.
		local removedAvailable: { Instance } = {}
		for source in availableBySource do
			if not liveAvailable[source] then
				table.insert(removedAvailable, source)
			end
		end
		for _, source in removedAvailable do
			stopWatching(source)
			availableBySource[source] = nil
			callbacks.onAvailableRemoved(source)
		end

		local removedUnavailable: { Instance } = {}
		for source in unavailableBySource do
			if not liveUnavailable[source] then
				table.insert(removedUnavailable, source)
			end
		end
		for _, source in removedUnavailable do
			unavailableBySource[source] = nil
			callbacks.onUnavailableRemoved(source)
		end

		local removedOrphans: { ModuleScript } = {}
		for orphan in orphansByModule do
			if not liveOrphans[orphan] then
				table.insert(removedOrphans, orphan)
			end
		end
		for _, orphan in removedOrphans do
			orphansByModule[orphan] = nil
			callbacks.onOrphanRemoved(orphan)
		end

		for _, storybook in snapshot.available do
			local source = storybook.source
			local previous = availableBySource[source]
			if previous == nil then
				availableBySource[source] = storybook
				callbacks.onAvailableAdded(storybook)
				startWatching(storybook)
			else
				availableBySource[source] = storybook
				if not areStoryRootsEqual(previous.storyRoots, storybook.storyRoots) then
					startWatching(storybook)
					callbacks.onAvailableUpdated(storybook)
				end
			end
		end

		for _, unavailable in snapshot.unavailable do
			local source = unavailable.storybook.source
			local previous = unavailableBySource[source]
			unavailableBySource[source] = unavailable
			if previous == nil then
				callbacks.onUnavailableAdded(unavailable)
			end
		end

		for _, orphan in snapshot.orphanedStories do
			if not orphansByModule[orphan] then
				orphansByModule[orphan] = true
				callbacks.onOrphanAdded(orphan)
			end
		end
	end

	local function getAvailableStorybook(source: Instance): LoadedStorybook?
		return availableBySource[source]
	end

	local function getUnavailableStorybook(source: Instance): UnavailableStorybook?
		return unavailableBySource[source]
	end

	local function destroy()
		for _, stop in stopWatchingBySource do
			stop()
		end
		table.clear(stopWatchingBySource)
		table.clear(availableBySource)
		table.clear(unavailableBySource)
		table.clear(orphansByModule)
	end

	return {
		reconcile = reconcile,
		getAvailableStorybook = getAvailableStorybook,
		getUnavailableStorybook = getUnavailableStorybook,
		destroy = destroy,
	}
end

return createStorybookDiscoveryReconciler

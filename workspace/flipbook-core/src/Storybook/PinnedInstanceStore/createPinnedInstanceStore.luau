local Charm = require("@pkg/Charm")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Sift = require("@pkg/Sift")

local LocalStorageStore = require("@root/Plugin/LocalStorageStore")

local getInstanceFromPath = FlipbookStorage.getInstanceFromPath
local getInstancePath = FlipbookStorage.getInstancePath

export type PinnedInstance = {
	path: string,
	instance: Instance?,
}

export type PinnedInstanceStore = {
	getPinnedInstances: () -> { PinnedInstance },
	isPinned: (instance: Instance) -> boolean,
	pin: (instance: Instance) -> (),
	unpin: (instance: Instance) -> (),
	waitForLoaded: () -> (),
}

local function createPinnedInstanceStore(): PinnedInstanceStore
	local localStorageStore = LocalStorageStore.get()

	local getPinnedPaths = Charm.computed(function()
		local storage = localStorageStore.getStorage()
		return storage.pinnedInstancePaths or {}
	end)

	local function setPinnedPaths(update: (prev: { string }) -> { string })
		localStorageStore.setStorage(function(prev)
			return Sift.Dictionary.join(prev, {
				pinnedInstancePaths = update(prev.pinnedInstancePaths or {}),
			})
		end)
	end

	local getPinnedInstances = Charm.computed(function()
		local pinnedPaths = getPinnedPaths()

		return Sift.List.map(pinnedPaths, function(pinnedPath)
			return {
				path = pinnedPath,
				instance = getInstanceFromPath(pinnedPath),
			} :: PinnedInstance
		end)
	end)

	local function pin(instance: Instance)
		setPinnedPaths(function(prev)
			return Sift.List.append(prev, getInstancePath(instance))
		end)
	end

	local function unpin(instance: Instance)
		setPinnedPaths(function(prev)
			return Sift.List.removeValue(prev, getInstancePath(instance))
		end)
	end

	local function isPinned(instance: Instance)
		return Sift.List.has(getPinnedPaths(), getInstancePath(instance))
	end

	local function waitForLoaded()
		return localStorageStore.waitForLoaded()
	end

	return {
		pin = pin,
		unpin = unpin,
		isPinned = isPinned,
		getPinnedInstances = getPinnedInstances,
		waitForLoaded = waitForLoaded,
	}
end

return createPinnedInstanceStore

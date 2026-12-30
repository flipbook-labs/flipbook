local Charm = require("@pkg/Charm")
local Sift = require("@pkg/Sift")

local LocalStorageStore = require("@root/Plugin/LocalStorageStore")

export type QuickstartStore = {
	getIsDismissed: () -> boolean,
	getIsLoading: () -> boolean,
	dismiss: () -> (),
	show: () -> (),
	waitForLoaded: () -> (),
}

type LocalStorage = typeof(LocalStorageStore.get())

local function createQuickstartStore(storageOverride: LocalStorage?): QuickstartStore
	local localStorageStore: LocalStorage = storageOverride or LocalStorageStore.get()

	local getIsDismissed = Charm.computed(function()
		return localStorageStore.getStorage().isQuickstartDismissed == true
	end)

	local function setDismissed(isDismissed: boolean)
		if localStorageStore.getIsLoading() then
			return
		end
		localStorageStore.setStorage(function(prev)
			return Sift.Dictionary.join(prev, {
				isQuickstartDismissed = isDismissed,
			})
		end)
	end

	local function dismiss()
		setDismissed(true)
	end

	local function show()
		setDismissed(false)
	end

	local function waitForLoaded()
		return localStorageStore.waitForLoaded()
	end

	return {
		getIsDismissed = getIsDismissed,
		getIsLoading = localStorageStore.getIsLoading,
		dismiss = dismiss,
		show = show,
		waitForLoaded = waitForLoaded,
	}
end

return createQuickstartStore

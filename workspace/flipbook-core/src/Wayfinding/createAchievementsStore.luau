local Charm = require("@pkg/Charm")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Sift = require("@pkg/Sift")
local t = require("@pkg/t")

local PluginStore = require("@root/Plugin/PluginStore")
local achievements = require("@root/Wayfinding/achievements")
local logCallbacks = require("@root/Common/logCallbacks")
local types = require("@root/Wayfinding/types")

type AchievementId = types.AchievementId
type AchievementsStorage = types.AchievementsStorage

local FAMILIAR_THRESHOLD = 3

export type AchievementsStore = {
	getCompleted: () -> { [string]: boolean },
	isCompleted: (id: AchievementId) -> boolean,
	markCompleted: (id: AchievementId) -> (),
	getCompletedCount: () -> number,
	getTotalCount: () -> number,
	getIsFamiliarUser: () -> boolean,
	getIsChecklistDismissed: () -> boolean,
	dismissChecklist: () -> (),
	showChecklist: () -> (),
	reset: () -> (),
	waitForLoaded: () -> (),
}

export type Options = {
	getPlugin: (() -> FlipbookRuntime.Pluginlike?)?,
}

local defaultValue: AchievementsStorage = {
	completed = {},
	isChecklistDismissed = false,
}

local validate = t.interface({
	completed = t.optional(t.map(t.string, t.boolean)),
	isChecklistDismissed = t.optional(t.boolean),
})

local function createAchievementsStore(options: Options?): AchievementsStore
	local settingsStore = FlipbookStorage.createPluginSettingsStore({
		storageKey = "FlipbookAchievements",
		defaultValue = defaultValue,
		validate = validate,
		getPlugin = if options and options.getPlugin
			then options.getPlugin
			else function()
				return PluginStore.get().getPlugin()
			end,
		log = logCallbacks,
	})

	local getCompleted = Charm.computed(function(): { [string]: boolean }
		return settingsStore.getStorage().completed or {}
	end)

	local getCompletedCount = Charm.computed(function(): number
		local completed = getCompleted()
		local count = 0
		for _, item in achievements do
			if completed[item.id] == true then
				count += 1
			end
		end
		return count
	end)

	local function getTotalCount(): number
		return #achievements
	end

	local getIsFamiliarUser = Charm.computed(function(): boolean
		return getCompletedCount() >= FAMILIAR_THRESHOLD
	end)

	local getIsChecklistDismissed = Charm.computed(function(): boolean
		return settingsStore.getStorage().isChecklistDismissed == true
	end)

	local function isCompleted(id: AchievementId): boolean
		return getCompleted()[id] == true
	end

	local function markCompleted(id: AchievementId)
		if settingsStore.getIsLoading() or Charm.untracked(getCompleted)[id] == true then
			return
		end

		settingsStore.setStorage(function(prev)
			local nextCompleted = Sift.Dictionary.join(prev.completed or {}, {
				[id] = true,
			})
			return Sift.Dictionary.join(prev, {
				completed = nextCompleted,
			})
		end)
	end

	local function dismissChecklist()
		if settingsStore.getIsLoading() then
			return
		end
		settingsStore.setStorage(function(prev)
			return Sift.Dictionary.join(prev, {
				isChecklistDismissed = true,
			})
		end)
	end

	local function showChecklist()
		if settingsStore.getIsLoading() then
			return
		end
		settingsStore.setStorage(function(prev)
			return Sift.Dictionary.join(prev, {
				isChecklistDismissed = false,
			})
		end)
	end

	local function reset()
		if settingsStore.getIsLoading() then
			return
		end
		settingsStore.setStorage({
			completed = {},
			isChecklistDismissed = false,
		})
	end

	local function waitForLoaded()
		settingsStore.waitForLoaded()
	end

	return {
		getCompleted = getCompleted,
		isCompleted = isCompleted,
		markCompleted = markCompleted,
		getCompletedCount = getCompletedCount,
		getTotalCount = getTotalCount,
		getIsFamiliarUser = getIsFamiliarUser,
		getIsChecklistDismissed = getIsChecklistDismissed,
		dismissChecklist = dismissChecklist,
		showChecklist = showChecklist,
		reset = reset,
		waitForLoaded = waitForLoaded,
	}
end

return createAchievementsStore

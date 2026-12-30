local JestGlobals = require("@pkg/JestGlobals")

local AchievementId = require("./AchievementId")
local MockPlugin = require("@root/Testing/MockPlugin")
local createAchievementsStore = require("./createAchievementsStore")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("persists completed achievements and checklist dismissal across store reloads", function()
	local sharedPlugin = MockPlugin.new()

	local firstSession = createAchievementsStore({
		getPlugin = function()
			return sharedPlugin
		end,
	})
	firstSession.waitForLoaded()

	expect(firstSession.getCompletedCount()).toBe(0)
	expect(firstSession.getTotalCount()).toBe(5)
	expect(firstSession.getIsFamiliarUser()).toBe(false)
	expect(firstSession.getIsChecklistDismissed()).toBe(false)

	firstSession.markCompleted(AchievementId.OpenedStory)
	firstSession.markCompleted(AchievementId.ChangedControl)
	firstSession.markCompleted(AchievementId.SwitchedTheme)
	firstSession.dismissChecklist()

	expect(firstSession.getCompletedCount()).toBe(3)
	expect(firstSession.getIsFamiliarUser()).toBe(true)
	expect(firstSession.getIsChecklistDismissed()).toBe(true)

	-- Wait for the settings effect to flush to plugin storage.
	task.wait()

	local secondSession = createAchievementsStore({
		getPlugin = function()
			return sharedPlugin
		end,
	})
	secondSession.waitForLoaded()

	expect(secondSession.isCompleted(AchievementId.OpenedStory)).toBe(true)
	expect(secondSession.isCompleted(AchievementId.ChangedControl)).toBe(true)
	expect(secondSession.isCompleted(AchievementId.SwitchedTheme)).toBe(true)
	expect(secondSession.isCompleted(AchievementId.PlayedJourney)).toBe(false)
	expect(secondSession.getCompletedCount()).toBe(3)
	expect(secondSession.getIsFamiliarUser()).toBe(true)
	expect(secondSession.getIsChecklistDismissed()).toBe(true)

	secondSession.showChecklist()
	expect(secondSession.getIsChecklistDismissed()).toBe(false)
end)

test("marks achievements idempotently and supports reset", function()
	local sharedPlugin = MockPlugin.new()
	local store = createAchievementsStore({
		getPlugin = function()
			return sharedPlugin
		end,
	})
	store.waitForLoaded()

	store.markCompleted(AchievementId.VisitedSettings)
	store.markCompleted(AchievementId.VisitedSettings)
	expect(store.getCompletedCount()).toBe(1)

	store.reset()
	expect(store.getCompletedCount()).toBe(0)
	expect(store.getIsFamiliarUser()).toBe(false)
end)

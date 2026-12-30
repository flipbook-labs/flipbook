local AchievementId = require("@root/Wayfinding/AchievementId")
local WayfindingTargetKind = require("@root/Wayfinding/WayfindingTargetKind")
local types = require("@root/Wayfinding/types")

type AchievementDefinition = types.AchievementDefinition

local ACHIEVEMENTS: { AchievementDefinition } = {
	{
		id = AchievementId.OpenedStory,
		title = "Open a story",
		description = "Select any story in the sidebar to preview it.",
		targetKind = WayfindingTargetKind.Story,
	},
	{
		id = AchievementId.ChangedControl,
		title = "Try story controls",
		description = "Change a value in the Controls panel to see live updates.",
		targetKind = WayfindingTargetKind.ControlsTab,
	},
	{
		id = AchievementId.SwitchedTheme,
		title = "Test color mode or theme",
		description = "Switch light, dark, or Foundation themes from the topbar or Settings.",
		targetKind = WayfindingTargetKind.ThemeSettings,
	},
	{
		id = AchievementId.PlayedJourney,
		title = "Play a Story Journey",
		description = "Open the Journeys tab and replay an interactive flow.",
		targetKind = WayfindingTargetKind.JourneysTab,
	},
	{
		id = AchievementId.VisitedSettings,
		title = "Explore Settings",
		description = "Review layout defaults and plugin preferences.",
		targetKind = WayfindingTargetKind.Settings,
	},
}

return ACHIEVEMENTS

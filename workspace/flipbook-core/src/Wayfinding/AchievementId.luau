export type AchievementId = "OpenedStory" | "ChangedControl" | "SwitchedTheme" | "PlayedJourney" | "VisitedSettings"

local AchievementId = table.freeze({
	OpenedStory = "OpenedStory" :: "OpenedStory",
	ChangedControl = "ChangedControl" :: "ChangedControl",
	SwitchedTheme = "SwitchedTheme" :: "SwitchedTheme",
	PlayedJourney = "PlayedJourney" :: "PlayedJourney",
	VisitedSettings = "VisitedSettings" :: "VisitedSettings",
})

return AchievementId

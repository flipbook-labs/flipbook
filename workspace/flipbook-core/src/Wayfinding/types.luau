local AchievementId = require("@root/Wayfinding/AchievementId")
local OnboardingContextMode = require("@root/Wayfinding/OnboardingContextMode")
local WayfindingTargetKind = require("@root/Wayfinding/WayfindingTargetKind")

export type AchievementId = AchievementId.AchievementId
export type OnboardingContextMode = OnboardingContextMode.OnboardingContextMode
export type WayfindingTargetKind = WayfindingTargetKind.WayfindingTargetKind

export type AchievementDefinition = {
	id: AchievementId,
	title: string,
	description: string,
	targetKind: WayfindingTargetKind,
}

export type AchievementsStorage = {
	completed: { [string]: boolean }?,
	isChecklistDismissed: boolean?,
}

export type OnboardingContext = {
	mode: OnboardingContextMode,
	shouldShowChecklistByDefault: boolean,
	shouldShowConciseEmptySetup: boolean,
	shouldPrioritizeTeamStories: boolean,
}

return nil

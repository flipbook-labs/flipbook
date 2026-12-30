local OnboardingContextMode = require("@root/Wayfinding/OnboardingContextMode")
local types = require("@root/Wayfinding/types")

type OnboardingContext = types.OnboardingContext

export type Options = {
	hasStorybooks: boolean,
	isFamiliarUser: boolean,
}

local function resolveOnboardingContext(options: Options): OnboardingContext
	if options.isFamiliarUser then
		if options.hasStorybooks then
			return {
				mode = OnboardingContextMode.ReturningUserExistingCodebase,
				shouldShowChecklistByDefault = false,
				shouldShowConciseEmptySetup = false,
				shouldPrioritizeTeamStories = true,
			}
		end

		return {
			mode = OnboardingContextMode.ReturningUserEmptyPlace,
			shouldShowChecklistByDefault = false,
			shouldShowConciseEmptySetup = true,
			shouldPrioritizeTeamStories = false,
		}
	end

	if options.hasStorybooks then
		return {
			mode = OnboardingContextMode.NewUserExistingCodebase,
			shouldShowChecklistByDefault = true,
			shouldShowConciseEmptySetup = false,
			shouldPrioritizeTeamStories = true,
		}
	end

	return {
		mode = OnboardingContextMode.NewUserEmptyPlace,
		shouldShowChecklistByDefault = true,
		shouldShowConciseEmptySetup = false,
		shouldPrioritizeTeamStories = false,
	}
end

return resolveOnboardingContext

export type OnboardingContextMode =
	"NewUserEmptyPlace"
	| "NewUserExistingCodebase"
	| "ReturningUserEmptyPlace"
	| "ReturningUserExistingCodebase"

local OnboardingContextMode = table.freeze({
	NewUserEmptyPlace = "NewUserEmptyPlace" :: "NewUserEmptyPlace",
	NewUserExistingCodebase = "NewUserExistingCodebase" :: "NewUserExistingCodebase",
	ReturningUserEmptyPlace = "ReturningUserEmptyPlace" :: "ReturningUserEmptyPlace",
	ReturningUserExistingCodebase = "ReturningUserExistingCodebase" :: "ReturningUserExistingCodebase",
})

return OnboardingContextMode

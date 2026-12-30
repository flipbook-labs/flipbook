local JestGlobals = require("@pkg/JestGlobals")

local OnboardingContextMode = require("./OnboardingContextMode")
local resolveOnboardingContext = require("./resolveOnboardingContext")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("new user in an empty place gets the Getting Started checklist", function()
	local context = resolveOnboardingContext({
		hasStorybooks = false,
		isFamiliarUser = false,
	})

	expect(context).toEqual({
		mode = OnboardingContextMode.NewUserEmptyPlace,
		shouldShowChecklistByDefault = true,
		shouldShowConciseEmptySetup = false,
		shouldPrioritizeTeamStories = false,
	})
end)

test("new teammate in an existing codebase prioritizes team stories alongside wayfinding", function()
	local context = resolveOnboardingContext({
		hasStorybooks = true,
		isFamiliarUser = false,
	})

	expect(context).toEqual({
		mode = OnboardingContextMode.NewUserExistingCodebase,
		shouldShowChecklistByDefault = true,
		shouldShowConciseEmptySetup = false,
		shouldPrioritizeTeamStories = true,
	})
end)

test("returning user in an empty place gets concise setup instead of beginner onboarding", function()
	local context = resolveOnboardingContext({
		hasStorybooks = false,
		isFamiliarUser = true,
	})

	expect(context).toEqual({
		mode = OnboardingContextMode.ReturningUserEmptyPlace,
		shouldShowChecklistByDefault = false,
		shouldShowConciseEmptySetup = true,
		shouldPrioritizeTeamStories = false,
	})
end)

test("returning user in an existing codebase sees no onboarding chrome", function()
	local context = resolveOnboardingContext({
		hasStorybooks = true,
		isFamiliarUser = true,
	})

	expect(context).toEqual({
		mode = OnboardingContextMode.ReturningUserExistingCodebase,
		shouldShowChecklistByDefault = false,
		shouldShowConciseEmptySetup = false,
		shouldPrioritizeTeamStories = true,
	})
end)

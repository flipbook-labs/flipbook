return {
	rootDir = script.Parent.Parent,
	testMatch = { "**/*.journey" },
	testPathIgnorePatterns = { "Packages", "RobloxPackages" },
	-- Journey tests send real input and wait for Studio to lay out and render
	-- between steps, so a journey through the app takes several seconds.
	testTimeout = 30000,
}

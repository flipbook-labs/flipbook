return {
	rootDir = script.Parent.Parent,
	testMatch = { "**/*.studio.spec" },
	testPathIgnorePatterns = { "Packages", "RobloxPackages" },
	-- Studio specs send real input and wait for Studio to lay out and render
	-- between steps, so a journey through the app takes several seconds.
	testTimeout = 30000,
}

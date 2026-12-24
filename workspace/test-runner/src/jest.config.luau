return {
	rootDir = script.Parent.Parent,
	testMatch = { "**/*.spec" },
	-- Journeys ending in `.journey` drive Flipbook with real input, which
	-- only works in Studio. `lute run test --studio` runs them with
	-- `jest.studio.config` instead.
	testPathIgnorePatterns = { "Packages", "RobloxPackages", "\\.journey" },
}

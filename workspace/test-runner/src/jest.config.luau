return {
	rootDir = script.Parent.Parent,
	testMatch = { "**/*.spec" },
	-- Specs ending in `.studio.spec` drive Flipbook with real input, which
	-- only works in Studio. `lute run test --studio` runs them with
	-- `jest.studio.config` instead.
	testPathIgnorePatterns = { "Packages", "RobloxPackages", "\\.studio\\.spec" },
}

return {
	rootDir = script.Parent.Parent,
	testMatch = { "**/*.spec" },
	-- Journeys ending in `.journey` drive Flipbook with real layout and virtual
	-- input, which headless Open Cloud cannot run. `lute run test --emulated --journeys`
	-- and `lute run test --studio` run them with `jest.studio.config` instead.
	testPathIgnorePatterns = { "Packages", "RobloxPackages", "\\.journey" },
}

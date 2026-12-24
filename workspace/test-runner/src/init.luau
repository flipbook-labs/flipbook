local Charm = require("@pkg/Charm")
local Jest = require("@pkg/Jest")

local createTestGateway = require("@root/createTestGateway")

local function runWithConfig(testConfig: ModuleScript, useMockScheduler: boolean)
	local workspaceRoot = script.Parent

	_G.__DEV__ = true
	_G.__ROACT_17_MOCK_SCHEDULER__ = useMockScheduler

	Charm.flags.strict = true
	Charm.flags.frozen = true

	local status, result = Jest.runCLI(workspaceRoot, {
		verbose = false,
		ci = false,
		testPathPattern = _G.JEST_TEST_PATH_PATTERN,
	}, { testConfig }):awaitStatus()

	if status == "Rejected" then
		print(result)
	end

	if status ~= "Resolved" or result.results.numFailedTestSuites > 0 or result.results.numFailedTests > 0 then
		error(1)
	end
end

local function runTests()
	runWithConfig(script["jest.config"], true)
end

local function runJourneys()
	-- Journeys drive real UI with virtual input, so React runs on its real
	-- Heartbeat scheduler rather than the mock scheduler (matching runStudioTests).
	runWithConfig(script["jest.studio.config"], false)
end

return {
	runTests = runTests,
	runJourneys = runJourneys,
	createTestGateway = createTestGateway,
}

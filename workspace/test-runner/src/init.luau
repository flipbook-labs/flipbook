local Charm = require("@pkg/Charm")
local Jest = require("@pkg/Jest")

local createTestGateway = require("@root/createTestGateway")

local function runTests()
	local workspaceRoot = script.Parent

	_G.__DEV__ = true
	_G.__ROACT_17_MOCK_SCHEDULER__ = true

	Charm.flags.strict = true
	Charm.flags.frozen = true

	local testConfig = script["jest.config"]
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

return {
	runTests = runTests,
	createTestGateway = createTestGateway,
}

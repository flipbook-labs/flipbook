local Charm = require("@pkg/Charm")
local Jest = require("@pkg/Jest")

local summarizeTestResults = require("@root/summarizeTestResults")
local types = require("@root/types")

type TestSummary = types.TestSummary

export type RunStudioTestsOptions = {
	--- Only run specs whose path matches this Jest pattern.
	testPathPattern: string?,
}

--[[
	Runs the `.studio.spec` modules with Jest and returns a summary of the
	results. Unlike the Open Cloud run, this happens inside Flipbook's dev
	plugin in a real Studio, so specs can send real input to a plugin widget.

	The specs get the same globals and Charm flags as in the Open Cloud run
	(see `init.luau`). The plugin keeps running after the specs finish, so these
	are put back afterwards and the rest of the plugin carries on as it was.
]]
local function runStudioTests(options: RunStudioTestsOptions): TestSummary
	local workspaceRoot = script.Parent.Parent

	local previousDev = _G.__DEV__
	local previousMockScheduler = _G.__ROACT_17_MOCK_SCHEDULER__
	local previousStrict = Charm.flags.strict
	local previousFrozen = Charm.flags.frozen

	_G.__DEV__ = true
	_G.__ROACT_17_MOCK_SCHEDULER__ = true
	Charm.flags.strict = true
	Charm.flags.frozen = true

	local ok, status, result = pcall(function()
		return Jest.runCLI(workspaceRoot, {
			verbose = false,
			ci = false,
			-- `lute run test --studio` reports a run with no matching specs itself,
			-- with a clearer message than Jest's rejection.
			passWithNoTests = true,
			testPathPattern = if options.testPathPattern then { options.testPathPattern } else nil,
		}, { script.Parent["jest.studio.config"] }):awaitStatus()
	end)

	_G.__DEV__ = previousDev
	_G.__ROACT_17_MOCK_SCHEDULER__ = previousMockScheduler
	Charm.flags.strict = previousStrict
	Charm.flags.frozen = previousFrozen

	if not ok then
		error(status, 0)
	end
	if status ~= "Resolved" then
		error(`Jest didn't finish: {result}`, 0)
	end

	return summarizeTestResults(result.results)
end

return runStudioTests

local types = require("@root/types")

type TestFailure = types.TestFailure
type TestSummary = types.TestSummary

-- The parts of Jest's aggregated results that the summary reads.
export type JestResults = {
	success: boolean,
	numPassedTests: number,
	numFailedTests: number,
	numTotalTests: number,
	numTotalTestSuites: number,
	testResults: {
		{
			testFilePath: string,
			failureMessage: string?,
			testResults: {
				{
					fullName: string,
					status: string,
					failureMessages: { string },
				}
			},
		}
	},
}

--[[
	Reduces Jest's aggregated results to counts and the failures, small enough
	to send back from a Studio run and print in a terminal.

	A spec module can fail without any test failing, for example when it throws
	while loading. Jest reports that only as the module's failure message, so it
	becomes a failure with no test name. When a test did fail, the module's
	message repeats what the failed tests already say, so it's left out.
]]
local function summarizeTestResults(results: JestResults): TestSummary
	local failures: { TestFailure } = {}

	for _, suite in results.testResults do
		local hasFailedTest = false
		for _, assertion in suite.testResults do
			if assertion.status == "failed" then
				hasFailedTest = true
				table.insert(failures, {
					path = suite.testFilePath,
					name = assertion.fullName,
					message = table.concat(assertion.failureMessages, "\n"),
				})
			end
		end

		if not hasFailedTest and suite.failureMessage then
			table.insert(failures, {
				path = suite.testFilePath,
				name = nil,
				message = suite.failureMessage,
			})
		end
	end

	return {
		isSuccess = results.success and #failures == 0,
		numPassedTests = results.numPassedTests,
		numFailedTests = results.numFailedTests,
		numTotalTests = results.numTotalTests,
		numTotalTestSuites = results.numTotalTestSuites,
		failures = failures,
	}
end

return summarizeTestResults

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
			testExecError: { message: string, stack: string? }?,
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

-- Jest records some module errors with an empty message and the errors in
-- the stack, so this joins whichever parts have text.
local function describeExecError(execError: { message: string, stack: string? }): string
	local parts: { string } = {}
	if execError.message ~= "" then
		table.insert(parts, execError.message)
	end
	if execError.stack and execError.stack ~= "" then
		table.insert(parts, execError.stack)
	end
	return table.concat(parts, "\n")
end

--[[
	Jest's aggregated results hold an entry for every test, passing or not.
	`lute run test --studio` prints only the totals and the failures, so this
	keeps just those: the counts, whether the run passed, and each failure's
	spec path, test name, and message. The summary travels back from Studio as
	one JSON line in its Output.

	A spec module can also fail outside its tests, for example when it throws
	while loading or an `afterAll` hook errors. That becomes a failure with no
	test name. When no test failed, its message is the module's whole failure
	message, or the error Jest records for the module if there's no failure
	message. When a test did fail too, the failure message repeats the failed
	tests, so the failure uses only the module's error.
]]
local function summarizeTestResults(results: JestResults): TestSummary
	local failures: { TestFailure } = {}
	local numFailedSpecModules = 0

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

		local execMessage = if suite.testExecError then describeExecError(suite.testExecError) else nil
		local moduleMessage = if hasFailedTest then execMessage else suite.failureMessage or execMessage

		if moduleMessage then
			numFailedSpecModules += 1
			table.insert(failures, {
				path = suite.testFilePath,
				name = nil,
				message = moduleMessage,
			})
		end
	end

	return {
		isSuccess = results.success and #failures == 0,
		numPassedTests = results.numPassedTests,
		numFailedTests = results.numFailedTests,
		numTotalTests = results.numTotalTests,
		numTotalTestSuites = results.numTotalTestSuites,
		numFailedSpecModules = numFailedSpecModules,
		failures = failures,
	}
end

return summarizeTestResults

export type TestFailure = {
	--- The spec module's path, as Jest reports it.
	path: string,
	--- The test's full name, or nil when the whole spec module failed to run.
	name: string?,
	message: string,
}

export type TestSummary = {
	isSuccess: boolean,
	numPassedTests: number,
	numFailedTests: number,
	numTotalTests: number,
	numTotalTestSuites: number,
	failures: { TestFailure },
}

return nil

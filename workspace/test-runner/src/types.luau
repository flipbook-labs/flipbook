export type TestFailure = {
	--- The spec module's path, as Jest reports it.
	path: string,
	--- The test's full name, or nil when the spec module failed outside its
	--- tests.
	name: string?,
	message: string,
}

export type TestSummary = {
	isSuccess: boolean,
	numPassedTests: number,
	numFailedTests: number,
	numTotalTests: number,
	numTotalTestSuites: number,
	--- How many spec modules failed outside their tests, such as by throwing
	--- while loading or in an `afterAll` hook.
	numFailedSpecModules: number,
	failures: { TestFailure },
}

return nil

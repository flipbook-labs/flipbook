local JestGlobals = require("@pkg/JestGlobals")

local summarizeTestResults = require("./summarizeTestResults")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("lists each failed test with its spec module and message", function()
	local summary = summarizeTestResults({
		success = false,
		numPassedTests = 1,
		numFailedTests = 1,
		numTotalTests = 2,
		numTotalTestSuites = 1,
		testResults = {
			{
				testFilePath = "workspace/flipbook-core/Foo.studio.spec",
				failureMessage = "the module's combined failure output",
				testResults = {
					{
						fullName = "Foo renders",
						status = "passed",
						failureMessages = {},
					},
					{
						fullName = "Foo toggles",
						status = "failed",
						failureMessages = { "first", "second" },
					},
				},
			},
		},
	})

	expect(summary.isSuccess).toBe(false)
	expect(summary.numPassedTests).toBe(1)
	expect(summary.numFailedTests).toBe(1)
	expect(summary.failures).toEqual({
		{
			path = "workspace/flipbook-core/Foo.studio.spec",
			name = "Foo toggles",
			message = "first\nsecond",
		},
	})
end)

test("reports a spec module that failed without a failing test", function()
	local summary = summarizeTestResults({
		success = false,
		numPassedTests = 0,
		numFailedTests = 0,
		numTotalTests = 0,
		numTotalTestSuites = 1,
		testResults = {
			{
				testFilePath = "workspace/flipbook-core/Broken.studio.spec",
				failureMessage = "attempt to index nil",
				testResults = {},
			},
		},
	})

	expect(summary.isSuccess).toBe(false)
	expect(summary.numFailedSpecModules).toBe(1)
	expect(summary.failures).toEqual({
		{
			path = "workspace/flipbook-core/Broken.studio.spec",
			message = "attempt to index nil",
		},
	})
end)

test("reports a spec module's own error alongside its failed tests", function()
	local summary = summarizeTestResults({
		success = false,
		numPassedTests = 0,
		numFailedTests = 1,
		numTotalTests = 1,
		numTotalTestSuites = 1,
		testResults = {
			{
				testFilePath = "workspace/flipbook-core/Foo.studio.spec",
				failureMessage = "the module's combined failure output",
				testExecError = {
					message = "",
					stack = "afterAll hook errored",
				},
				testResults = {
					{
						fullName = "Foo toggles",
						status = "failed",
						failureMessages = { "expected true" },
					},
				},
			},
		},
	})

	expect(summary.numFailedSpecModules).toBe(1)
	expect(summary.failures).toEqual({
		{
			path = "workspace/flipbook-core/Foo.studio.spec",
			name = "Foo toggles",
			message = "expected true",
		},
		{
			path = "workspace/flipbook-core/Foo.studio.spec",
			message = "afterAll hook errored",
		},
	} :: { unknown })
end)

test("has no failures when every test passes", function()
	local summary = summarizeTestResults({
		success = true,
		numPassedTests = 2,
		numFailedTests = 0,
		numTotalTests = 2,
		numTotalTestSuites = 1,
		testResults = {
			{
				testFilePath = "workspace/flipbook-core/Foo.studio.spec",
				testResults = {
					{
						fullName = "Foo renders",
						status = "passed",
						failureMessages = {},
					},
				},
			},
		},
	})

	expect(summary.isSuccess).toBe(true)
	expect(summary.numFailedSpecModules).toBe(0)
	expect(summary.failures).toEqual({})
end)

local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.13.1")
local fs = require("@std/fs")
local json = require("@std/json")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")

local rojoBuild = require("@scripts/lib/rojoBuild")
local runStudioScript = require("@scripts/lib/studio/runStudioScript")

local run = FlipbookBatteries.run

-- `.lute/tasks/run-studio-tests.luau` prints its result on a line that starts
-- with this.
local RESULT_PREFIX = "FLIPBOOK_STUDIO_TESTS_RESULT "

-- Covers Studio's launch, the specs, and its exit. A run that takes longer is
-- treated as stuck, and Studio is killed.
local TIMEOUT_SECONDS = 300

type TestFailure = {
	path: string,
	name: string?,
	message: string,
}

type TestSummary = {
	isSuccess: boolean,
	numPassedTests: number,
	numFailedTests: number,
	numTotalTests: number,
	numTotalTestSuites: number,
	numFailedSpecModules: number,
	failures: { TestFailure },
}

-- The gateway names this field, so it can't follow the `no_error_field` lint
-- rule's preference for `err` or `problem`.
-- lute-lint-ignore(no_error_field)
type GatewayResponse = {
	ok: boolean,
	result: TestSummary?,
	error: string?,
}

export type RunStudioSpecsOptions = {
	--- Only run specs whose path matches this Jest pattern.
	testPathPattern: string?,
}

local function findResultLine(output: string): string?
	for _, line in output:split("\n") do
		if line:sub(1, #RESULT_PREFIX) == RESULT_PREFIX then
			return line:sub(#RESULT_PREFIX + 1)
		end
	end
	return nil
end

local function printSummary(summary: TestSummary)
	for _, failure in summary.failures do
		local title = if failure.name then `{failure.path} › {failure.name}` else failure.path
		print(`FAIL {title}`)
		print(failure.message)
		print()
	end

	local moduleFailures = if summary.numFailedSpecModules > 0
		then `; {summary.numFailedSpecModules} spec modules failed outside their tests`
		else ""
	print(
		`Studio specs: {summary.numPassedTests} passed, {summary.numFailedTests} failed, {summary.numTotalTests} total, in {summary.numTotalTestSuites} spec modules{moduleFailures}`
	)
end

--[[
	Runs the `.studio.spec` modules in a new Roblox Studio and prints the
	results. Returns whether every spec passed.

	The specs run inside Flipbook's dev plugin, whose test gateway gives them a
	plugin widget to send real input to. So the dev plugin is built first, and
	`lute run build plugin` writes it into Studio's Plugins folder. Studio then opens an empty place, runs
	`.lute/tasks/run-studio-tests.luau` through `--task RunScript`, and quits.
]]
local function runStudioSpecs(options: RunStudioSpecsOptions): boolean
	run("lute", {
		"run",
		"build",
		"plugin",
		"--channel",
		"dev",
	})

	local workspaceNode: { [string]: unknown } = {
		["$className"] = "Workspace",
	}
	if options.testPathPattern then
		workspaceNode["$attributes"] = {
			TestPathPattern = options.testPathPattern,
		}
	end

	local placePath = rojoBuild({
		-- Each run gets its own place, so runs from two checkouts at once
		-- don't open each other's place and its filter.
		output = path.join(system.tmpdir(), `flipbook-studio-tests-{process.pid()}.rbxl`),
		project = {
			name = "FlipbookStudioTests",
			tree = {
				["$className"] = "DataModel",
				Workspace = workspaceNode,
			},
		},
	})

	print("Running Studio specs in a new Roblox Studio...")
	local ok, resultOrProblem = pcall(function()
		return runStudioScript({
			place = placePath,
			script = ".lute/tasks/run-studio-tests.luau",
			timeout = TIMEOUT_SECONDS,
		})
	end)
	fs.remove(placePath)
	if not ok then
		error(resultOrProblem, 0)
	end
	local result = resultOrProblem :: runStudioScript.RunStudioScriptResult

	if result.isTimedOut then
		print(`Studio didn't finish within {TIMEOUT_SECONDS} seconds, so it was killed`)
		return false
	end

	local resultLine = findResultLine(result.output)
	if not resultLine then
		print("Studio finished without reporting results. Its output was:")
		print(result.output)
		return false
	end

	local response = json.deserialize(resultLine) :: GatewayResponse
	if not response.ok or not response.result then
		print(`The Studio specs couldn't run: {response.error}`)
		return false
	end

	if response.result.numTotalTestSuites == 0 then
		print("No .studio.spec modules matched, so nothing ran")
		return false
	end

	printSummary(response.result)
	return response.result.isSuccess
end

return runStudioSpecs

local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.13.1")
local fs = require("@std/fs")
local json = require("@std/json")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")
local task = require("@std/task")

local rojoBuild = require("@scripts/lib/rojoBuild")
local runStudioScript = require("@scripts/lib/studio/runStudioScript")

local run = FlipbookBatteries.run

-- `.lute/tasks/run-studio-tests.luau` prints its result on a line that starts
-- with this.
local RESULT_PREFIX = "FLIPBOOK_STUDIO_TESTS_RESULT "

-- Covers Studio's launch, the specs, and its exit. A run that takes longer is
-- treated as stuck, and Studio is killed.
local TIMEOUT_SECONDS = 300

-- Every checkout builds into Studio's shared Plugins folder, so only one
-- Studio spec run can build and run at a time. A lock older than a full build
-- plus Studio timeout is assumed to be left behind by a killed process.
local LOCK_FILENAME = "flipbook-studio-tests.lock"
local LOCK_POLL_SECONDS = 0.5
local LOCK_STALE_SECONDS = TIMEOUT_SECONDS + 120
local LOCK_WAIT_TIMEOUT_SECONDS = TIMEOUT_SECONDS + 120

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

local function tryAcquireLock(lockPath: path.Path): (boolean, unknown)
	local ok, handleOrProblem = pcall(fs.open, lockPath, "x")
	if not ok then
		return false, handleOrProblem
	end

	local handle = handleOrProblem :: fs.File
	local wrote, writeProblem = pcall(function()
		fs.write(handle, `{process.pid()}\n`)
		fs.close(handle)
	end)
	if not wrote then
		pcall(fs.close, handle)
		pcall(fs.remove, lockPath)
		error(writeProblem, 0)
	end

	return true, nil
end

local function withRunLock<T>(callback: () -> T): T
	local lockPath = path.join(system.tmpdir(), LOCK_FILENAME)
	local startedWaitingAt = os.clock()
	local hasPrintedWaitMessage = false

	while true do
		local acquired, problem = tryAcquireLock(lockPath)
		if acquired then
			break
		end

		if not fs.exists(lockPath) then
			local retried, retryProblem = tryAcquireLock(lockPath)
			if retried then
				break
			end
			if not fs.exists(lockPath) then
				error(retryProblem or problem, 0)
			end
		end

		local hasMetadata, metadata = pcall(fs.metadata, lockPath)
		if hasMetadata and os.time() - metadata.modified:toSeconds() > LOCK_STALE_SECONDS then
			pcall(fs.remove, lockPath)
			continue
		end

		if os.clock() - startedWaitingAt >= LOCK_WAIT_TIMEOUT_SECONDS then
			error(
				`timed out waiting for another Studio spec run to release {lockPath}. Remove it if no other run is active`
			)
		end

		if not hasPrintedWaitMessage then
			print("Waiting for another Studio spec run to finish...")
			hasPrintedWaitMessage = true
		end
		task.wait(LOCK_POLL_SECONDS)
	end

	local ok, resultOrProblem = pcall(callback)
	pcall(fs.remove, lockPath)
	if not ok then
		error(resultOrProblem, 0)
	end
	return resultOrProblem :: T
end

--[[
	Runs the `.studio.spec` modules in a new Roblox Studio and prints the
	results. Returns whether every spec passed.

	The specs run inside Flipbook's dev plugin, whose test gateway gives them a
	plugin widget to send real input to. So the dev plugin is built first, and
	`lute run build plugin` writes it into Studio's Plugins folder. A shared
	lock serializes the build and Studio run so another checkout can't
	overwrite the plugin before Studio loads it. Studio then opens an empty
	place, runs `.lute/tasks/run-studio-tests.luau` through `--task RunScript`,
	and quits.
]]
local function runStudioSpecs(options: RunStudioSpecsOptions): boolean
	local result = withRunLock(function(): runStudioScript.RunStudioScriptResult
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
		return resultOrProblem :: runStudioScript.RunStudioScriptResult
	end)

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

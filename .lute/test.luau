local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.14.0")
local cli = require("@lpm/batteries@v1.0.1-nightly.20261219/cli")
local fs = require("@std/fs")
local json = require("@std/json")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")

local ensureRobloxFonts = require("@scripts/lib/ensureRobloxFonts")
local project = require("@repo/project")
local rojoBuild = require("@scripts/lib/rojoBuild")
local runStudioSpecs = require("@scripts/lib/runStudioSpecs")

local run = FlipbookBatteries.run

FlipbookBatteries.dotenv()

local args = cli.parser()

args:add("apiKey", "option", {
	help = "Open Cloud API key used for running Luau Execution. Can also be "
		.. "supplied by the ROBLOX_API_KEY environment variable",
	aliases = { "k" },
})

args:add("filter", "option", {
	help = "Specify a filepath pattern to match for when running tests",
})
args:add("place", "option", {
	help = "Path to the test place file to build or run",
	default = tostring(path.join(system.tmpdir(), "tests-place.rbxl")),
})
args:add("build-only", "flag", {
	help = "Build the test place without running cloud tests",
})
args:add("run-only", "flag", {
	help = "Run cloud tests from an existing test place",
})
args:add("emulated", "flag", {
	help = "Run the Jest unit suite locally in the emulated r-interface runtime instead of Open Cloud",
})
args:add("journeys", "flag", {
	help = "Run the .journey modules in the emulated r-interface runtime instead of unit specs",
})
args:add("studio", "flag", {
	help = "Run the .journey modules in a local Roblox Studio instead of the Open Cloud suite",
})

args:parse({ ... })

if args:has("studio") then
	local passed = runStudioSpecs({
		testPathPattern = args:get("filter"),
	})
	process.exit(if passed then 0 else 1)
end

local isJourneys = args:has("journeys")
local isEmulated = args:has("emulated") or isJourneys
local buildOnly = args:has("build-only")
local runOnly = args:has("run-only")
if buildOnly and runOnly then
	error("--build-only and --run-only cannot be used together")
end

-- The flag comes first because `.env.template` sets ROBLOX_API_KEY to an empty
-- string, which would otherwise hide a key passed with --apiKey.
local apiKey = args:get("apiKey")
if not apiKey or apiKey == "" then
	apiKey = process.env.ROBLOX_API_KEY
end
if not buildOnly and not isEmulated and (not apiKey or apiKey == "") then
	error(table.concat({
		"Cloud tests need an Open Cloud API key, from ROBLOX_API_KEY in .env or the --apiKey flag.",
		"Run `lute run test --emulated` to execute the Jest suite offline through r-interface, or open a draft pull request and let CI run the cloud tests.",
	}, "\n\n"))
end

local placePath = args:get("place")
assert(typeof(placePath) == "string", `bad value for place (string expected, got {typeof(placePath)})`)

if not runOnly then
	local filter = args:get("filter")
	process.env.JEST_TEST_PATH_PATTERN = if filter then filter else ""

	run("lute", {
		"run",
		"build",
		"plugin",
		"--channel",
		"dev",
		"--clean",
		"--skip-reload",
	})

	local builtPlacePath = rojoBuild({
		output = placePath,
		project = {
			name = "Flipbook",
			tree = {
				["$className"] = "DataModel",
				Workspace = {
					["$properties"] = {
						SignalBehavior = "Immediate",
					},
				},
				ServerScriptService = {
					["$properties"] = {
						LoadStringEnabled = true,
					},
				},
				ReplicatedStorage = {
					Flipbook = {
						["$path"] = tostring(path.join(project.BUILD_PATH, "dev", "roblox")),
					},
				},
			},
		},
	})

	print(`Built test place: {builtPlacePath}`)
end

if not buildOnly then
	if isEmulated then
		local fetchedContentDir = ensureRobloxFonts()
		if fetchedContentDir then
			process.env.R_INTERFACE_ROBLOX_CONTENT = fetchedContentDir
		end

		--[[
			`r-interface record` runs the embedded `r-engine` VM with the full
			GUI layout and `UserInputService:CreateVirtualInput` layer installed.
			Client play mode gives specs `RenderStepped` and a real viewport,
			plugin identity (5) permits writing `ModuleScript.Source` for reload
			tests, `--load-module` enables `debug.loadmodule` for Jest, and
			`--seconds` sets the virtual-time budget for async specs. Output is
			discarded from a temporary directory after the run finishes.
		]]
		local recordOutDir = path.join(system.tmpdir(), `flipbook-emulated-tests-{process.pid()}`)
		if fs.exists(recordOutDir) then
			fs.removeDirectory(recordOutDir, { recursive = true })
		end

		local harness = if isJourneys
			then ".lute/tasks/run-emulated-journeys.luau"
			else ".lute/tasks/run-emulated-tests.luau"
		local secondsBudget = if isJourneys then "60" else "15"

		local result = process.run({
			"r-interface",
			"record",
			"--harness",
			harness,
			"--out",
			tostring(recordOutDir),
			"--snapshot",
			placePath,
			"--run-context",
			"client",
			"--mode",
			"play",
			"--identity",
			"5",
			"--viewport",
			"1280x800",
			"--load-module",
			"--seconds",
			secondsBudget,
			"--verbose",
		})

		if fs.exists(recordOutDir) then
			fs.removeDirectory(recordOutDir, { recursive = true })
		end

		if result.stderr ~= "" then
			print(result.stderr)
		end

		local ok, parsed = pcall(json.deserialize, result.stdout)
		local report = if ok then json.asObject(parsed) else nil
		if not report and result.stdout ~= "" then
			print(result.stdout)
		end

		local passed = result.ok and report ~= nil and report.status == "ok"
		process.exit(if passed then 0 else 1)
	end

	run("rocale", {
		"run",
		"--script",
		".lute/tasks/run-tests.luau",
		"--load.place",
		placePath,
		"--universeId",
		process.env.ROBLOX_UNIT_TESTING_UNIVERSE_ID,
		"--placeId",
		process.env.ROBLOX_UNIT_TESTING_PLACE_ID,
		"--output",
		tostring(path.join(system.tmpdir(), "tests.rbxl")),
	}, {
		env = {
			ROBLOX_API_KEY = apiKey,
		},
	})
end

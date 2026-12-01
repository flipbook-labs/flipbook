local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.13.1")
local cli = require("@lpm/batteries@v1.0.1-nightly.20261115/cli")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")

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
args:add("studio", "flag", {
	help = "Run the .studio.spec modules in a local Roblox Studio instead of the Open Cloud suite",
})

args:parse({ ... })

if args:has("studio") then
	local passed = runStudioSpecs({
		testPathPattern = args:get("filter"),
	})
	process.exit(if passed then 0 else 1)
end

local buildOnly = args:has("build-only")
local runOnly = args:has("run-only")
if buildOnly and runOnly then
	error("--build-only and --run-only cannot be used together")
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
	local apiKey = process.env.ROBLOX_API_KEY or args:get("apiKey")
	if not apiKey or apiKey == "" then
		error(
			"A valid Open Cloud API key must be supplied with either the --apiKey flag or the ROBLOX_API_KEY environment variable"
		)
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

local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.13.1")
local cli = require("@lpm/batteries@v1.0.1-nightly.20261115/cli")
local fs = require("@std/fs")
local path = require("@std/path")
local pp = require("@lpm/batteries@v1.0.1-nightly.20261115/pp")
local process = require("@std/process")
local richterm = require("@lpm/batteries@v1.0.1-nightly.20261115/richterm")
local toml = require("@lpm/batteries@v1.0.1-nightly.20261115/toml")

local buildSystem = require("@scripts/lib/build-system")
local getStudioPluginsPath = require("@scripts/lib/getStudioPluginsPath")
local project = require("@repo/project")
local rojoBuild = require("@scripts/lib/rojoBuild")

local copyInto = FlipbookBatteries.copyInto
local run = FlipbookBatteries.run
local watch = FlipbookBatteries.watch

local WALLY_MANIFEST_PATH = path.resolve("wally.toml")

type BuildContext = buildSystem.BuildContext

FlipbookBatteries.dotenv()

local OPTION_DEFAULTS: { [string]: string } = {
	channel = "prod",
	target = "roblox",
	output = tostring(path.join(getStudioPluginsPath(), project.PLUGIN_FILENAME)),
}

local function addBuildOptions(parser: cli.Parser)
	parser:add("channel", "option", {
		help = `Channel to build for: "dev", "beta", or "prod" (default)`,
		aliases = { "c" },
	})
	parser:add("target", "option", {
		help = `Target to build for: "roblox" (default) or "rotriever"`,
		aliases = { "t" },
	})
	parser:add("output", "option", {
		help = "Full path to the rbxm file to build. Defaults to Studio's plugins folder",
		aliases = { "o" },
	})
	parser:add("watch", "flag", {
		help = "Watch for changes and recompile automatically",
		aliases = { "w" },
	})
	parser:add("skip-reload", "flag", {
		help = "Skip reloading the plugin in Roblox Studio",
	})
	parser:add("clean", "flag", {
		help = "Performs a full rebuild of the project",
	})
end

local args = cli.parser()

args:add("script", "positional", {
	help = "Path to the script being run. Provided automatically by Lute",
})
addBuildOptions(args)
addBuildOptions(args:subcommand("plugin", {
	help = "Build the plugin's rbxm file. Runs when no subcommand is given",
}))
addBuildOptions(args:subcommand("workspace", {
	help = "Compile the plugin's source into the build folder without making an rbxm file",
}))
addBuildOptions(args:subcommand("storybook", {
	help = "Build the place that hosts Flipbook's own Stories",
}))

args:parse({ ... })

local selected, selectedArgs = args:selected()
local subcommand = selected or "plugin"

--[[
	Options before a subcommand's name go to the top-level parser, and options
	after it go to the subcommand's own parser. Neither parser sets defaults,
	so an option given in either place is found here, and OPTION_DEFAULTS
	fills in the rest.
]]
local function getOption(name: string): string
	local value = (if selectedArgs then selectedArgs:get(name) else nil) or args:get(name) or OPTION_DEFAULTS[name]
	if value == nil then
		error(`no default for option "{name}"`)
	end
	return value
end

local function hasFlag(name: string): boolean
	return (selectedArgs ~= nil and selectedArgs:has(name)) or args:has(name)
end

--[[
	The top-level parser takes the script's path as a positional, so it passes
	along any bare word it doesn't recognize instead of rejecting it. Without
	this check, a mistyped subcommand would build the plugin.
]]
for _, parser in { args, selectedArgs } do
	local unknown = parser:forwarded()
	assert(unknown == nil or #unknown == 0, `Unknown command: {table.concat(unknown or {}, " ")}\n{args:help()}`)
end

local channel = getOption("channel")
assert(
	channel == "dev" or channel == "beta" or channel == "prod",
	`bad value for channel (must be one of "dev", "beta", or "prod", got "{channel}")`
)

local target = getOption("target")
assert(
	target == "roblox" or target == "rotriever",
	`bad value for target (must be one of "roblox" or "rotriever", got "{target}")`
)

local output = getOption("output")

local function readWallyManifestAsync()
	return toml.deserialize(fs.readFileToString(WALLY_MANIFEST_PATH))
end

local function getCommitHash()
	local commitHash = run("git", { "rev-parse", "--short", "HEAD" }, {
		captureOutput = true,
	})
	assert(commitHash ~= nil and commitHash ~= "", "commit hash is empty")
	return commitHash
end

-- This environment variable comes from `.env` and is required to be set. This
-- condition just makes sure if it's _not_ set that the user will then go and
-- get their `.env` file in order
if not process.env.BASE_URL then
	error(table.concat({
		"One or more critical environment variables are not set.",
		"Please make sure to copy `.env.template` to `.env`. If you already have a `.env` file, make sure the environment variables from the template match your local copy",
	}, "\n\n"))
end

local context: BuildContext = {
	channel = channel,
	target = target,
	shouldRebuild = hasFlag("clean"),
	dest = path.join(project.BUILD_PATH, channel, target),
	env = {
		BUILD_VERSION = (readWallyManifestAsync() :: { package: { version: string } }).package.version,
		BUILD_CHANNEL = if channel == "prod" then "production" elseif channel == "beta" then "beta" else "development",
		BUILD_HASH = getCommitHash(),
		BUILD_TARGET = target,
		BASE_URL = process.env.BASE_URL,
		LOG_LEVEL = process.env.LOG_LEVEL,
	},
	cache = buildSystem.readBuildCacheAsync(),
}

local function buildPluginBinary()
	if subcommand ~= "plugin" then
		return
	end

	buildSystem.runBuildGroupAsync({
		name = "🔌 plugin binary",
		paths = { context.dest },
		context = context,
		step = function()
			local dest = path.resolve(path.join(context.dest, "..", project.PLUGIN_FILENAME))

			rojoBuild({
				output = dest,
				project = {
					name = "Flipbook",
					emitLegacyScripts = false,
					tree = {
						["$path"] = tostring(path.resolve(context.dest)),
					},
				},
			})

			if hasFlag("skip-reload") then
				if output:match(tostring(getStudioPluginsPath())) then
					return
				end
			end

			copyInto(dest, output)
		end,
	})
end

local function build()
	local startTime = os.clock()

	local contextNoCache = table.clone(context) :: { [string]: unknown }
	contextNoCache.cache = nil
	print(richterm.dim(`build context: {pp(contextNoCache)}`))

	buildSystem.compileAsync(context)
	buildSystem.writeBuildCacheAsync(context.cache)

	buildPluginBinary()

	print(`build completed in {("%.2f"):format(os.clock() - startTime)}s`)
end

--[[
	Builds the storybook placefile that hosts our stories. The bundle gets sent
	along by the deploy-storybook action and published with the latest version of
	Flipbook to the experience.

	Check out Flipbook's own storybook here:
	https://www.roblox.com/games/139676401890813/Flipbook-Stories
]]
local function buildStorybookPlace()
	run("lute", {
		"run",
		"build",
		"workspace",
		"--channel",
		"dev",
		"--clean",
	})

	local placePath = rojoBuild({
		output = path.join(project.BUILD_PATH, "flipbook-storybook.rbxl"),
		project = {
			name = "Flipbook Stories",
			emitLegacyScripts = false,
			tree = {
				["$className"] = "DataModel",
				ReplicatedStorage = {
					FlipbookWorkspace = {
						["$className"] = "Folder",
						Packages = {
							["$path"] = tostring(project.PACKAGES_PATH),
						},
						RobloxPackages = {
							["$path"] = tostring(project.ROBLOX_PACKAGES_PATH),
						},
						workspace = {
							["$path"] = tostring(path.join(project.BUILD_PATH, "dev/roblox/workspace")),
						},
					},
				},
			},
		},
	})

	print(`Built storybook place: {placePath}`)
end

if subcommand == "storybook" then
	buildStorybookPlace()
	return
end

build()

if hasFlag("watch") then
	local function onChanged(filePath: path.Path)
		-- A dev build recompiles only the workspace member that changed. A
		-- prod or beta build has removed the packages nothing required, and
		-- the change may require one of them, so it runs the full build.
		if channel == "dev" and tostring(filePath):match(tostring(project.WORKSPACE_PATH)) then
			local memberPath = tostring(filePath):match(`({project.WORKSPACE_PATH}/[%w%-]+)/`)
			buildSystem.compileWorkspaceMemberAsync(memberPath, context)
			buildSystem.writeBuildCacheAsync(context.cache)

			buildPluginBinary()
		else
			build()
		end
	end

	watch({
		roots = {
			tostring(project.SOURCE_PATH),
			tostring(project.WORKSPACE_PATH),
		},
		excludedFilePatterns = {
			".*Packages",
			"build",
		},
		onChanged = onChanged,
	})
end

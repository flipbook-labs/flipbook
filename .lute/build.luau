local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.14.0")
local fs = require("@std/fs")
local path = require("@std/path")
local pp = require("@lpm/batteries@v1.0.1-nightly.20261219/pp")
local process = require("@std/process")
local richterm = require("@lpm/batteries@v1.0.1-nightly.20261219/richterm")
local toml = require("@lpm/batteries@v1.0.1-nightly.20261219/toml")

local buildPackageAsync = require("@scripts/lib/buildPackageAsync")
local buildSystem = require("@scripts/lib/build-system")
local getStudioPluginsPath = require("@scripts/lib/getStudioPluginsPath")
local parseBuildArgs = require("@scripts/lib/parseBuildArgs")
local project = require("@repo/project")
local rojoBuild = require("@scripts/lib/rojoBuild")

local copyInto = FlipbookBatteries.copyInto
local run = FlipbookBatteries.run
local watch = FlipbookBatteries.watch

local WALLY_MANIFEST_PATH = path.resolve("wally.toml")

type BuildContext = buildSystem.BuildContext

FlipbookBatteries.dotenv()

local buildArgs = parseBuildArgs({ ... }, tostring(path.join(getStudioPluginsPath(), project.PLUGIN_FILENAME)))
local subcommand = buildArgs.subcommand
local channel = buildArgs.channel
local target = buildArgs.target
local output = buildArgs.output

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
	shouldRebuild = buildArgs.clean,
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

			if buildArgs.skipReload then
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

if subcommand == "package" then
	buildPackageAsync(channel)
	return
end

build()

if buildArgs.watch then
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

--[[
	Publishes Flipbook release artifacts.

	Usage:
	  lute run publish plugin [--channel <dev | beta | prod>] [--file <path>] [--apiKey <key>]
	  lute run publish plugin --smoketest [--file <path>] [--apiKey <key>]
	  lute run publish api

	`publish plugin` uploads a built `.rbxm` (`Flipbook.rbxm` in the working
	directory by default; build one with `lute run build plugin --output
	Flipbook.rbxm` or pass `--file`) to the Creator Store asset mapped by
	`ASSET_NAMES_BY_CHANNEL` in `creator-store.luau`. `--smoketest` uploads to
	the smoketest asset regardless of channel. Credentials come from
	`ROBLOX_API_KEY` (environment or `.env`), falling back to `--apiKey`.

	`publish api` publishes the Flipbook companion package
	(`workspace/flipbook-api`; build it first with `lute run build api`) to
	Wally. When `WALLY_REGISTRY_TOKEN` is set in the environment or `.env`, this
	signs in with that token first, replacing any saved token; otherwise it uses
	the saved one.
]]
local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.14.0")
local fs = require("@std/fs")
local path = require("@std/path")
local process = require("@std/process")

local creatorStore = require("@repo/creator-store")
local parsePublishArgs = require("@scripts/lib/parsePublishArgs")
local project = require("@repo/project")
local publishPluginAsync = require("@scripts/lib/creator-store/publishPluginAsync")

local run = FlipbookBatteries.run

FlipbookBatteries.dotenv()

local function publishPlugin(publishArgs: parsePublishArgs.PluginPublishArgs)
	local apiKey = process.env.ROBLOX_API_KEY
	if apiKey == nil or apiKey == "" then
		apiKey = publishArgs.apiKey
	end
	assert(
		apiKey ~= nil and apiKey ~= "",
		"An Open Cloud API key must be supplied with either --apiKey or ROBLOX_API_KEY"
	)

	assert(
		fs.exists(publishArgs.file),
		`{publishArgs.file} doesn't exist. Build it first with \`lute run build plugin\``
	)

	local assetName = if publishArgs.smoketest
		then creatorStore.AssetName.Smoketest
		else creatorStore.ASSET_NAMES_BY_CHANNEL[publishArgs.channel]
	local assetId = creatorStore.ASSETS[assetName].assetId

	print(`Publishing {publishArgs.file} to the {assetName} asset ({string.format("%d", assetId)})`)
	local versionNumber = publishPluginAsync(publishArgs.file, assetName, apiKey)
	print(`Published version {versionNumber}: https://create.roblox.com/store/asset/{string.format("%d", assetId)}`)
end

local function publishApi()
	local packageDir = path.join(project.WORKSPACE_PATH, "flipbook-api")

	local token = process.env.WALLY_REGISTRY_TOKEN
	if token ~= nil and token ~= "" then
		-- Use `process.run` directly because `FlipbookBatteries.run` prints the
		-- command line, which would expose the token in logs.
		local login = process.run({
			"wally",
			"login",
			"--token",
			token,
		})
		assert(login.ok, `wally login failed: {login.stderr}`)
	end

	run("wally", { "publish" }, {
		cwd = packageDir,
	})
end

local publishArgs = parsePublishArgs({ ... }, project.PLUGIN_FILENAME)

if publishArgs.subcommand == "plugin" then
	publishPlugin(publishArgs)
elseif publishArgs.subcommand == "api" then
	publishApi()
end

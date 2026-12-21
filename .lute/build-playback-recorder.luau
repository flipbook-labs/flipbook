local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.13.1")
local cli = require("@lpm/batteries@v1.0.1-nightly.20261115/cli")
local fs = require("@std/fs")
local path = require("@std/path")

local getStudioPluginsPath = require("@scripts/lib/getStudioPluginsPath")
local project = require("@repo/project")
local rojoBuild = require("@scripts/lib/rojoBuild")

local copyInto = FlipbookBatteries.copyInto
local run = FlipbookBatteries.run

local PLUGIN_FILENAME = "PlaybackRecorder.rbxm"

local STARTER_SCRIPT_SOURCE = [[
local RunService = game:GetService("RunService")

if RunService:IsRunning() or not RunService:IsEdit() then
	return
end

-- Set before requiring React so a dev Flipbook plugin mutating `_G.__DEV__`
-- later in the same Edit DataModel cannot flip ReactFiberStack mid-session.
_G.__DEV__ = true

local root = script.Parent
local packages = root:WaitForChild("Packages")
local workspaceFolder = root:WaitForChild("workspace")

-- Storyteller mutates loaded package state during renders (storyteller#100).
local Charm = require(packages:WaitForChild("Charm"))
Charm.flags.frozen = false

local PlaybackRecorder = require(workspaceFolder:WaitForChild("playback-recorder"))
local destroy = PlaybackRecorder.createPlaybackRecorderPlugin(plugin)

plugin.Unloading:Connect(destroy)
]]

local args = cli.parser()
args:add("script", "positional", {
	help = "Path to the script being run. Provided automatically by Lute",
})
args:add("output", "option", {
	help = "Full path to the rbxm file to build",
	aliases = { "o" },
	default = tostring(path.join(getStudioPluginsPath(), PLUGIN_FILENAME)),
})
args:add("clean", "flag", {
	help = "Performs a full rebuild of the workspace before packing",
})
args:parse({ ... })

local output = args:get("output") :: string

local buildArgs: { string | path.Pathlike } = {
	"run",
	"build",
	"workspace",
	"--channel",
	"dev",
}
if args:has("clean") then
	table.insert(buildArgs, "--clean")
end
run("lute", { table.unpack(buildArgs) })

local entryDir = path.join(project.BUILD_PATH, "dev/playback-recorder-entry")
fs.createDirectory(entryDir, {
	makeParents = true,
})
local starterPath = path.join(entryDir, "PlaybackRecorder.plugin.luau")
fs.writeStringToFile(starterPath, STARTER_SCRIPT_SOURCE)

local dest = path.join(project.BUILD_PATH, "dev", PLUGIN_FILENAME)

local workspaceBuildRoot = path.join(project.BUILD_PATH, "dev/roblox/workspace")

rojoBuild({
	output = dest,
	project = {
		name = "PlaybackRecorder",
		emitLegacyScripts = false,
		tree = {
			["$className"] = "Folder",
			PlaybackRecorder = {
				["$path"] = tostring(starterPath),
			},
			Packages = {
				["$path"] = tostring(path.join(project.BUILD_PATH, "dev/roblox/Packages")),
			},
			RobloxPackages = {
				["$path"] = tostring(path.join(project.BUILD_PATH, "dev/roblox/RobloxPackages")),
			},
			workspace = {
				["$className"] = "Folder",
				["flipbook-agents"] = {
					["$path"] = tostring(path.join(workspaceBuildRoot, "flipbook-agents")),
				},
				["flipbook-core"] = {
					["$path"] = tostring(path.join(workspaceBuildRoot, "flipbook-core")),
				},
				["flipbook-telemetry"] = {
					["$path"] = tostring(path.join(workspaceBuildRoot, "flipbook-telemetry")),
				},
				["playback-recorder"] = {
					["$path"] = tostring(path.join(workspaceBuildRoot, "playback-recorder")),
				},
			},
		},
	},
})

copyInto(dest, output)
print(`Built PlaybackRecorder plugin to {output}`)

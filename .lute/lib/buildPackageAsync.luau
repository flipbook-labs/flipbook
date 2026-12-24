local CodeQuality = require("@lpm/code-quality@v0.11.0")
local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.14.0")
local fs = require("@std/fs")
local path = require("@std/path")
local system = require("@std/system")

local project = require("@repo/project")
local types = require("@scripts/lib/build-system/types")

local copyInto = FlipbookBatteries.copyInto
local run = FlipbookBatteries.run

local PACKAGE_DIR = path.join(project.WORKSPACE_PATH, "flipbook-api")
local SOURCE_DIR = path.join(PACKAGE_DIR, "src")
local DIST_DIR = path.join(PACKAGE_DIR, "dist")
local BUILD_PROJECT = path.join(PACKAGE_DIR, "build.project.json")
local SOURCEMAP_PATH = path.join(PACKAGE_DIR, "sourcemap-build.json")

local function buildPackageAsync(_channel: types.Channel)
	local startTime = os.clock()

	if fs.exists(DIST_DIR) then
		fs.removeDirectory(DIST_DIR, {
			recursive = true,
		})
	end

	copyInto(SOURCE_DIR, DIST_DIR)

	-- Prune test and story files before running convertRequire so the
	-- standalone zero-dependency sourcemap never tries to resolve dev-only
	-- `@pkg/*` requires from specs.
	for _, pattern in project.PROD_CONFIG.prunedFiles do
		run("find", {
			DIST_DIR,
			"-type",
			"f",
			"-name",
			`"{pattern}"`,
			"-delete",
		})
	end

	--[[
		CodeQuality resolves sourcemap file paths relative to the sourcemap's
		directory, so generate the standalone sourcemap inside `PACKAGE_DIR`
		where `build.project.json` lives and clean it up afterward.
	]]
	run("rojo", {
		"sourcemap",
		BUILD_PROJECT,
		"-o",
		SOURCEMAP_PATH,
	}, {
		cwd = PACKAGE_DIR,
	})

	local ok, err = pcall(function()
		CodeQuality.build({
			sourceFolder = path.format(SOURCE_DIR),
			buildFolder = path.format(DIST_DIR),
			sourcemap = path.format(SOURCEMAP_PATH),
		})
	end)

	if fs.exists(SOURCEMAP_PATH) then
		fs.remove(SOURCEMAP_PATH)
	end

	if not ok then
		error(err)
	end

	local archivePath = path.join(system.tmpdir(), "flipbook-api-wally.zip")
	run("wally", {
		"package",
		"--output",
		archivePath,
	}, {
		cwd = PACKAGE_DIR,
	})
	fs.remove(archivePath)

	print(`built companion package in {("%.2f"):format(os.clock() - startTime)}s`)
end

return buildPackageAsync

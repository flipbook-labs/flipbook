local fs = require("@std/fs")
local path = require("@std/path")
local process = require("@std/process")

local buildDesktopPlayArgs = require("@scripts/lib/buildDesktopPlayArgs")
local parseDesktopArgs = require("@scripts/lib/parseDesktopArgs")
local project = require("@repo/project")

local desktopArgs = parseDesktopArgs({ ... })

local function resolveRojoProjectPath(targetPath: string): string
	local resolved = path.resolve(targetPath)
	if not fs.exists(resolved) then
		error(`Rojo project path does not exist: {resolved}`)
	end

	if fs.type(resolved) == "dir" then
		local defaultProject = path.join(resolved, "default.project.json")
		if not fs.exists(defaultProject) then
			error(`No default.project.json found in {resolved}`)
		end
		return tostring(defaultProject)
	end

	return tostring(resolved)
end

local function runCommand(argv: { string })
	local result = process.run(argv, {
		stdio = "inherit",
	})
	if not result.ok then
		process.exit(result.exitcode)
	end
end

local rojoProjectPath: string? = if desktopArgs.project then resolveRojoProjectPath(desktopArgs.project) else nil
local placePath: string? = if desktopArgs.place then tostring(path.resolve(desktopArgs.place)) else nil

if placePath and not fs.exists(placePath) then
	error(`Place file does not exist: {placePath}`)
end

if not desktopArgs.skipBuild then
	local buildCommand = {
		"lute",
		"run",
		"build",
		"plugin",
		"--channel",
		desktopArgs.channel,
		"--skip-reload",
	}
	if desktopArgs.clean then
		table.insert(buildCommand, "--clean")
	end
	runCommand(buildCommand)
end

local pluginPath = path.join(project.BUILD_PATH, desktopArgs.channel, project.PLUGIN_FILENAME)
if not fs.exists(pluginPath) then
	error(`Built plugin not found at {pluginPath}. Re-run without --skip-build.`)
end

local playArgs = buildDesktopPlayArgs({
	pluginPath = tostring(pluginPath),
	rojoProjectPath = rojoProjectPath,
	placePath = placePath,
	viewport = desktopArgs.viewport,
	scale = desktopArgs.scale,
	fullscreen = desktopArgs.fullscreen,
})

local launchCommand = { "r-interface" }
table.move(playArgs, 1, #playArgs, 2, launchCommand)

runCommand(launchCommand)

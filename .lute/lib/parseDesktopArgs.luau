local cli = require("@lpm/batteries@v1.0.1-nightly.20261219/cli")

export type DesktopChannel = "dev" | "prod"

export type DesktopArgs = {
	project: string?,
	place: string?,
	channel: DesktopChannel,
	viewport: string,
	scale: string,
	clean: boolean,
	skipBuild: boolean,
	fullscreen: boolean,
}

local DEFAULT_VIEWPORT = "1280x800"
local DEFAULT_SCALE = "1"

--[[
	Parses arguments for `lute run desktop`. `argv` starts with the script's
	path, matching Lute's `{ ... }` convention.

	When neither `--project` nor `--place` is set, the channel defaults to
	`dev` so Flipbook's own workspace stories are included. When targeting an
	external project or place, it defaults to `prod` so Flipbook's own
	development stories stay out of the sidebar.
]]
local function parseDesktopArgs(argv: { string }): DesktopArgs
	local args = cli.parser()

	args:add("script", "positional", {
		help = "Path to the script being run. Provided automatically by Lute",
	})
	args:add("project", "option", {
		help = "Path to a Rojo project file (*.project.json) or directory containing default.project.json",
		aliases = { "p" },
	})
	args:add("place", "option", {
		help = "Path to a Roblox place file (.rbxl or .rbxlx)",
	})
	args:add("channel", "option", {
		help = `Flipbook build channel: "dev" or "prod"`,
		aliases = { "c" },
	})
	args:add("viewport", "option", {
		help = `Window size in GUI pixels (default: "{DEFAULT_VIEWPORT}")`,
	})
	args:add("scale", "option", {
		help = `Device pixel scale (default: "{DEFAULT_SCALE}")`,
	})
	args:add("clean", "flag", {
		help = "Perform a full rebuild before launching",
	})
	args:add("skip-build", "flag", {
		help = "Reuse the existing built Flipbook.rbxm without rebuilding",
	})
	args:add("fullscreen", "flag", {
		help = "Open the window fullscreen",
	})

	args:parse(argv)

	local unknown = args:forwarded()
	if unknown and #unknown > 0 then
		error(`Unknown arguments: {table.concat(unknown, " ")}\n{args:help()}`)
	end

	local projectPath = args:get("project")
	local placePath = args:get("place")
	if projectPath and placePath then
		error("--project and --place cannot be used together")
	end

	local defaultChannel: DesktopChannel = if projectPath or placePath then "prod" else "dev"
	local channel = args:get("channel") or defaultChannel
	if channel ~= "dev" and channel ~= "prod" then
		error(`bad value for channel (must be "dev" or "prod", got "{channel}")`)
	end

	return {
		project = projectPath,
		place = placePath,
		channel = channel :: DesktopChannel,
		viewport = args:get("viewport") or DEFAULT_VIEWPORT,
		scale = args:get("scale") or DEFAULT_SCALE,
		clean = args:has("clean"),
		skipBuild = args:has("skip-build"),
		fullscreen = args:has("fullscreen"),
	}
end

return parseDesktopArgs

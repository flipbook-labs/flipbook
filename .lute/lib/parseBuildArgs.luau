local cli = require("@lpm/batteries@v1.0.1-nightly.20261219/cli")

local types = require("@scripts/lib/build-system/types")

export type BuildArgs = {
	subcommand: "plugin" | "workspace" | "storybook" | "package",
	channel: types.Channel,
	target: types.Target,
	output: string,
	clean: boolean,
	watch: boolean,
	skipReload: boolean,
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

--[[
	Parses the arguments to `lute run build`. `argv` starts with the script's
	path, the way Lute passes it. `defaultOutput` is where the rbxm file goes
	when `--output` isn't given.

	A bare `lute run build` builds the plugin, the same as `lute run build
	plugin`. Errors on a word that isn't a subcommand, and on an unknown
	channel or target.
]]
local function parseBuildArgs(argv: { string }, defaultOutput: string): BuildArgs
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
	addBuildOptions(args:subcommand("package", {
		help = "Build the Flipbook companion package into workspace/flipbook-api/dist and verify the Wally archive",
	}))

	args:parse(argv)

	local selected, selectedArgs = args:selected()

	--[[
		The top-level parser takes the script's path as a positional, so it
		passes along any bare word it doesn't recognize instead of rejecting it.
		Without this check, a mistyped subcommand would build the plugin.
	]]
	for _, parser in { args, selectedArgs } do
		local unknown = parser:forwarded()
		if unknown and #unknown > 0 then
			error(`Unknown command: {table.concat(unknown, " ")}\n{args:help()}`)
		end
	end

	--[[
		Options before a subcommand's name go to the top-level parser, and
		options after it go to the subcommand's own parser. Neither parser sets
		defaults, so an option given in either place is found here.
	]]
	local function getOption(name: string): string?
		return (if selectedArgs then selectedArgs:get(name) else nil) or args:get(name)
	end

	local function hasFlag(name: string): boolean
		return (selectedArgs ~= nil and selectedArgs:has(name)) or args:has(name)
	end

	local channel = getOption("channel") or "prod"
	if channel ~= "dev" and channel ~= "beta" and channel ~= "prod" then
		error(`bad value for channel (must be one of "dev", "beta", or "prod", got "{channel}")`)
	end

	local target = getOption("target") or "roblox"
	if target ~= "roblox" and target ~= "rotriever" then
		error(`bad value for target (must be one of "roblox" or "rotriever", got "{target}")`)
	end

	-- The checks above narrow each value to its union, which the type
	-- checker can't follow through string comparisons.
	return {
		subcommand = (selected or "plugin") :: "plugin" | "workspace" | "storybook" | "package",
		channel = channel :: types.Channel,
		target = target :: types.Target,
		output = getOption("output") or defaultOutput,
		clean = hasFlag("clean"),
		watch = hasFlag("watch"),
		skipReload = hasFlag("skip-reload"),
	}
end

return parseBuildArgs

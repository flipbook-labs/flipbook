local test = require("@std/test")

local parseBuildArgs = require("./parseBuildArgs")

local SCRIPT = ".lute/build.luau"
local DEFAULT_OUTPUT = "/plugins/Flipbook.rbxm"

local function parse(...: string): parseBuildArgs.BuildArgs
	return parseBuildArgs({ SCRIPT, ... }, DEFAULT_OUTPUT)
end

-- Returns the error `parse` raises for these arguments, or nil when it
-- doesn't raise one.
local function parseError(...: string): string?
	local ok, err = pcall(parse, ...)
	return if ok then nil else tostring(err)
end

test.suite("parseBuildArgs", function(suite)
	suite:case("builds the prod plugin to the default output when given no arguments", function(assert)
		local buildArgs = parse()
		assert.eq(buildArgs.subcommand, "plugin")
		assert.eq(buildArgs.channel, "prod")
		assert.eq(buildArgs.target, "roblox")
		assert.eq(buildArgs.output, DEFAULT_OUTPUT)
		assert.eq(buildArgs.clean, false)
		assert.eq(buildArgs.watch, false)
		assert.eq(buildArgs.skipReload, false)
	end)

	suite:case("builds the plugin when only options are given", function(assert)
		local buildArgs = parse("--channel", "dev", "--clean")
		assert.eq(buildArgs.subcommand, "plugin")
		assert.eq(buildArgs.channel, "dev")
		assert.eq(buildArgs.clean, true)
	end)

	suite:case("reads options given after a subcommand", function(assert)
		local buildArgs = parse("plugin", "--channel", "dev", "--output", "out.rbxm", "--skip-reload")
		assert.eq(buildArgs.subcommand, "plugin")
		assert.eq(buildArgs.channel, "dev")
		assert.eq(buildArgs.output, "out.rbxm")
		assert.eq(buildArgs.skipReload, true)
	end)

	suite:case("reads options given before a subcommand", function(assert)
		local buildArgs = parse("--channel", "beta", "-w", "workspace", "-t", "rotriever")
		assert.eq(buildArgs.subcommand, "workspace")
		assert.eq(buildArgs.channel, "beta")
		assert.eq(buildArgs.target, "rotriever")
		assert.eq(buildArgs.watch, true)
	end)

	suite:case("prefers an option given after the subcommand over one given before it", function(assert)
		assert.eq(parse("--channel", "beta", "plugin", "--channel", "dev").channel, "dev")
	end)

	suite:case("selects the storybook subcommand", function(assert)
		assert.eq(parse("storybook").subcommand, "storybook")
	end)

	suite:case("selects the package subcommand", function(assert)
		local buildArgs = parse("package", "--channel", "dev")
		assert.eq(buildArgs.subcommand, "package")
		assert.eq(buildArgs.channel, "dev")
	end)

	suite:case("rejects a word that isn't a subcommand", function(assert)
		local err = parseError("bogus")
		assert.neq(err, nil)
		assert.neq((err :: string):find("Unknown command: bogus", 1, true), nil)
	end)

	suite:case("rejects an extra word after a subcommand", function(assert)
		local err = parseError("plugin", "extra")
		assert.neq(err, nil)
		assert.neq((err :: string):find("Unknown command: extra", 1, true), nil)
	end)

	suite:case("rejects an unknown option", function(assert)
		local err = parseError("plugin", "--nope")
		assert.neq(err, nil)
		assert.neq((err :: string):find("Unknown argument: nope", 1, true), nil)
	end)

	suite:case("rejects an unknown channel or target", function(assert)
		assert.neq(parseError("--channel", "staging"), nil)
		assert.neq(parseError("plugin", "--target", "web"), nil)
	end)
end)

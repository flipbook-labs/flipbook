local test = require("@std/test")

local parseDesktopArgs = require("./parseDesktopArgs")

local SCRIPT = ".lute/desktop.luau"

local function parse(...: string): parseDesktopArgs.DesktopArgs
	return parseDesktopArgs({ SCRIPT, ... })
end

local function parseError(...: string): string?
	local ok, err = pcall(parse, ...)
	return if ok then nil else tostring(err)
end

test.suite("parseDesktopArgs", function(suite)
	suite:case("defaults to the dev channel and desktop window size with no arguments", function(assert)
		local desktopArgs = parse()
		assert.eq(desktopArgs.project, nil)
		assert.eq(desktopArgs.place, nil)
		assert.eq(desktopArgs.channel, "dev")
		assert.eq(desktopArgs.viewport, "1280x800")
		assert.eq(desktopArgs.scale, "1")
		assert.eq(desktopArgs.clean, false)
		assert.eq(desktopArgs.skipBuild, false)
		assert.eq(desktopArgs.fullscreen, false)
	end)

	suite:case("defaults to the prod channel when targeting an external Rojo project", function(assert)
		local desktopArgs = parse("--project", "../other-game/default.project.json")
		assert.eq(desktopArgs.project, "../other-game/default.project.json")
		assert.eq(desktopArgs.place, nil)
		assert.eq(desktopArgs.channel, "prod")
	end)

	suite:case("defaults to the prod channel when targeting a place file", function(assert)
		local desktopArgs = parse("--place", "../other-game/place.rbxl")
		assert.eq(desktopArgs.place, "../other-game/place.rbxl")
		assert.eq(desktopArgs.project, nil)
		assert.eq(desktopArgs.channel, "prod")
	end)

	suite:case("honors explicit channel, window, and build flags", function(assert)
		local desktopArgs = parse(
			"--project",
			"my.project.json",
			"--channel",
			"dev",
			"--viewport",
			"1600x900",
			"--scale",
			"2",
			"--clean",
			"--skip-build",
			"--fullscreen"
		)
		assert.eq(desktopArgs.project, "my.project.json")
		assert.eq(desktopArgs.channel, "dev")
		assert.eq(desktopArgs.viewport, "1600x900")
		assert.eq(desktopArgs.scale, "2")
		assert.eq(desktopArgs.clean, true)
		assert.eq(desktopArgs.skipBuild, true)
		assert.eq(desktopArgs.fullscreen, true)
	end)

	suite:case("rejects combining --project and --place", function(assert)
		local err = parseError("--project", "default.project.json", "--place", "game.rbxl")
		assert.neq(err, nil)
		assert.neq((err :: string):find("--project", 1, true), nil)
		assert.neq((err :: string):find("--place", 1, true), nil)
	end)

	suite:case("rejects an unsupported channel", function(assert)
		local err = parseError("--channel", "beta")
		assert.neq(err, nil)
		assert.neq((err :: string):find("beta", 1, true), nil)
	end)

	suite:case("rejects unexpected positional arguments and unknown flags", function(assert)
		local extraErr = parseError("unexpected")
		assert.neq(extraErr, nil)
		assert.neq((extraErr :: string):find("unexpected", 1, true), nil)

		local flagErr = parseError("--bogus")
		assert.neq(flagErr, nil)
		assert.neq((flagErr :: string):find("bogus", 1, true), nil)
	end)
end)

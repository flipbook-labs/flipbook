local test = require("@std/test")

local buildDesktopPlayArgs = require("./buildDesktopPlayArgs")

test.suite("buildDesktopPlayArgs", function(suite)
	suite:case("mounts Flipbook directly in a chrome-free play window when no target is set", function(assert)
		local playArgs = buildDesktopPlayArgs({
			pluginPath = "/repo/build/dev/Flipbook.rbxm",
			viewport = "1280x800",
			scale = "1",
			fullscreen = false,
		})

		assert.eq(playArgs[1], "play")
		assert.eq(playArgs[2], "--mount")
		assert.eq(playArgs[3], "ReplicatedStorage/Flipbook=/repo/build/dev/Flipbook.rbxm")
		assert.eq(playArgs[4], "--viewport")
		assert.eq(playArgs[5], "1280x800")
		assert.eq(playArgs[6], "--scale")
		assert.eq(playArgs[7], "1")
		assert.eq(playArgs[8], "--topbar-inset")
		assert.eq(playArgs[9], "0")
		assert.eq(playArgs[10], "--client-profile")
		assert.eq(playArgs[11], '{"playerScripts":false}')
		assert.eq(#playArgs, 11)
	end)

	suite:case("passes --rojo before mounting Flipbook when targeting a Rojo project", function(assert)
		local playArgs = buildDesktopPlayArgs({
			pluginPath = "/repo/build/prod/Flipbook.rbxm",
			rojoProjectPath = "/game/default.project.json",
			viewport = "1440x900",
			scale = "1",
			fullscreen = false,
		})

		assert.eq(playArgs[1], "play")
		assert.eq(playArgs[2], "--rojo")
		assert.eq(playArgs[3], "/game/default.project.json")
		assert.eq(playArgs[4], "--mount")
		assert.eq(playArgs[5], "ReplicatedStorage/Flipbook=/repo/build/prod/Flipbook.rbxm")
	end)

	suite:case("passes --snapshot before mounting Flipbook when targeting a place file", function(assert)
		local playArgs = buildDesktopPlayArgs({
			pluginPath = "/repo/build/prod/Flipbook.rbxm",
			placePath = "/game/experience.rbxl",
			viewport = "1280x800",
			scale = "1",
			fullscreen = true,
		})

		assert.eq(playArgs[1], "play")
		assert.eq(playArgs[2], "--snapshot")
		assert.eq(playArgs[3], "/game/experience.rbxl")
		assert.eq(playArgs[4], "--mount")
		assert.eq(playArgs[5], "ReplicatedStorage/Flipbook=/repo/build/prod/Flipbook.rbxm")
		assert.eq(playArgs[#playArgs], "--fullscreen")
	end)
end)

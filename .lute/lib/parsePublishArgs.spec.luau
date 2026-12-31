local test = require("@std/test")

local creatorStore = require("@repo/creator-store")
local parsePublishArgs = require("./parsePublishArgs")

local SCRIPT = ".lute/publish.luau"
local DEFAULT_FILE = "Flipbook.rbxm"

local function parse(...: string): parsePublishArgs.PublishArgs
	return parsePublishArgs({ SCRIPT, ... }, DEFAULT_FILE)
end

-- Returns the error `parse` raises for these arguments, or nil when it
-- doesn't raise one.
local function parseError(...: string): string?
	local ok, err = pcall(parse, ...)
	return if ok then nil else tostring(err)
end

test.suite("parsePublishArgs", function(suite)
	suite:case("requires a subcommand", function(assert)
		local err = parseError()
		assert.neq(err, nil)
		assert.neq((err :: string):find('Expected a subcommand ("plugin" or "api")', 1, true), nil)
	end)

	suite:case("parses default options for plugin", function(assert)
		local publishArgs = parse("plugin")
		assert.eq(publishArgs.subcommand, "plugin")
		if publishArgs.subcommand == "plugin" then
			assert.eq(publishArgs.channel, creatorStore.ChannelName.Dev)
			assert.eq(publishArgs.smoketest, false)
			assert.eq(publishArgs.file, DEFAULT_FILE)
			assert.eq(publishArgs.apiKey, nil)
		end
	end)

	suite:case("parses explicit options for plugin", function(assert)
		local publishArgs = parse("plugin", "--channel", "prod", "--file", "out.rbxm", "--smoketest", "-k", "secret")
		assert.eq(publishArgs.subcommand, "plugin")
		if publishArgs.subcommand == "plugin" then
			assert.eq(publishArgs.channel, creatorStore.ChannelName.Prod)
			assert.eq(publishArgs.smoketest, true)
			assert.eq(publishArgs.file, "out.rbxm")
			assert.eq(publishArgs.apiKey, "secret")
		end
	end)

	suite:case("selects the api subcommand", function(assert)
		local publishArgs = parse("api")
		assert.eq(publishArgs.subcommand, "api")
	end)

	suite:case("rejects a word that isn't a subcommand", function(assert)
		local err = parseError("bogus")
		assert.neq(err, nil)
		assert.neq((err :: string):find("Unknown command: bogus", 1, true), nil)
	end)

	suite:case("rejects an extra word after a subcommand", function(assert)
		local err = parseError("api", "extra")
		assert.neq(err, nil)
		assert.neq((err :: string):find("Unknown command: extra", 1, true), nil)
	end)

	suite:case("rejects an unknown channel", function(assert)
		local err = parseError("plugin", "--channel", "staging")
		assert.neq(err, nil)
		assert.neq((err :: string):find("bad value for channel", 1, true), nil)
	end)

	suite:case("rejects plugin options on the api subcommand", function(assert)
		assert.neq(parseError("api", "--channel", "prod"), nil)
	end)
end)

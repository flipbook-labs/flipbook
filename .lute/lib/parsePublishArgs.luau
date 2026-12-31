local cli = require("@lpm/batteries@v1.0.1-nightly.20261219/cli")

local creatorStore = require("@repo/creator-store")

export type PluginPublishArgs = {
	subcommand: "plugin",
	channel: creatorStore.ChannelName,
	smoketest: boolean,
	file: string,
	apiKey: string?,
}

export type ApiPublishArgs = {
	subcommand: "api",
}

export type PublishArgs = PluginPublishArgs | ApiPublishArgs

--[[
	Parses arguments for `lute run publish`. `argv` starts with the script's
	path, the way Lute passes it. `defaultFile` is the `.rbxm` path uploaded by
	`publish plugin` when `--file` isn't given.

	Publishing always requires a subcommand (`plugin` or `api`), so running a
	bare `lute run publish` fails instead of uploading anything by accident.
]]
local function parsePublishArgs(argv: { string }, defaultFile: string): PublishArgs
	local args = cli.parser()

	args:add("script", "positional", {
		help = "Path to the script being run. Provided automatically by Lute",
	})

	local pluginArgs = args:subcommand("plugin", {
		help = "Publish a built Flipbook plugin (.rbxm) to the Creator Store",
	})
	pluginArgs:add("channel", "option", {
		help = `The channel being published: "dev", "beta", or "prod"`,
		default = "dev",
	})
	pluginArgs:add("smoketest", "flag", {
		help = "Publish to the smoketest asset that pull requests use",
	})
	pluginArgs:add("file", "option", {
		help = "The plugin build to upload",
		default = defaultFile,
	})
	pluginArgs:add("apiKey", "option", {
		help = "Open Cloud API key, used when the ROBLOX_API_KEY environment variable is empty",
		aliases = { "k" },
	})

	args:subcommand("api", {
		help = "Publish the Flipbook companion package (workspace/flipbook-api) to Wally",
	})

	args:parse(argv)

	local selected, selectedArgs = args:selected()

	--[[
		`batteries/cli` collects unrecognized bare words in `forwarded()` on
		both the root parser and the selected subcommand parser instead of
		raising an error during `parse`. Reject them here so mistyped
		subcommands or extra arguments fail cleanly.
	]]
	for _, parser in { args, selectedArgs } do
		local unknown = parser:forwarded()
		if unknown and #unknown > 0 then
			error(`Unknown command: {table.concat(unknown, " ")}\n{args:help()}`)
		end
	end

	if selected == "api" then
		return {
			subcommand = "api",
		}
	end

	if selected == "plugin" and selectedArgs ~= nil then
		-- `--channel` accepts the lowercase names `lute run build` uses, while
		-- `creatorStore.ASSET_NAMES_BY_CHANNEL` keys them in Title Case.
		local channelArg = assert(selectedArgs:get("channel"))
		local channel: creatorStore.ChannelName? = nil
		for name in creatorStore.ASSET_NAMES_BY_CHANNEL do
			if name:lower() == channelArg then
				channel = name
			end
		end
		assert(channel, `bad value for channel (must be one of "dev", "beta", or "prod", got "{channelArg}")`)

		return {
			subcommand = "plugin",
			channel = channel,
			smoketest = selectedArgs:has("smoketest"),
			file = assert(selectedArgs:get("file")),
			apiKey = selectedArgs:get("apiKey"),
		}
	end

	error(`Expected a subcommand ("plugin" or "api"):\n{args:help()}`)
end

return parsePublishArgs

export type DesktopPlayOptions = {
	pluginPath: string,
	rojoProjectPath: string?,
	placePath: string?,
	viewport: string,
	scale: string,
	fullscreen: boolean,
}

-- Disables Roblox's default PlayerScripts so camera and movement scripts do not
-- run alongside Flipbook.
local CLIENT_PROFILE = '{"playerScripts":false}'

--[[
	Builds the argument list for `r-interface` (the emulated Roblox runtime),
	starting with the `play` subcommand, so Flipbook opens without Roblox's
	topbar inset or default PlayerScripts.

	`options.pluginPath` must point to Flipbook's built `.rbxm` model. That
	model bakes `RunContext` (`Server` and `Client`) into Flipbook's embedded
	starter scripts so they execute from `ReplicatedStorage/Flipbook`. Mounting
	the `.rbxm` directly instead of Flipbook's source folder lets them run
	alongside a target Rojo project even when that project uses legacy scripts.
]]
local function buildDesktopPlayArgs(options: DesktopPlayOptions): { string }
	local playArgs: { string } = { "play" }

	if options.rojoProjectPath then
		table.insert(playArgs, "--rojo")
		table.insert(playArgs, options.rojoProjectPath)
	elseif options.placePath then
		table.insert(playArgs, "--snapshot")
		table.insert(playArgs, options.placePath)
	end

	table.insert(playArgs, "--mount")
	table.insert(playArgs, `ReplicatedStorage/Flipbook={options.pluginPath}`)
	table.insert(playArgs, "--viewport")
	table.insert(playArgs, options.viewport)
	table.insert(playArgs, "--scale")
	table.insert(playArgs, options.scale)
	table.insert(playArgs, "--topbar-inset")
	table.insert(playArgs, "0")
	table.insert(playArgs, "--client-profile")
	table.insert(playArgs, CLIENT_PROFILE)

	if options.fullscreen then
		table.insert(playArgs, "--fullscreen")
	end

	return playArgs
end

return buildDesktopPlayArgs

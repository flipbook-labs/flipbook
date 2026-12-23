local fs = require("@std/fs")
local json = require("@std/json")
local net = require("@std/net")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")

local CLIENT_VERSION_URL = "https://clientsettings.roblox.com/v2/client-version/WindowsStudio64"
local MACOS_STUDIO_FONTS = "/Applications/RobloxStudio.app/Contents/Resources/content/fonts"

local function hasLocalStudioFonts(): boolean
	if fs.exists(MACOS_STUDIO_FONTS) then
		return true
	end

	local localAppData = process.env.LOCALAPPDATA
	if localAppData and localAppData ~= "" then
		local versionsDir = path.join(localAppData, "Roblox", "Versions")
		if fs.exists(versionsDir) then
			return true
		end
	end

	return false
end

--[[
	Ensures Roblox's built-in font files are available to the emulated runtime
	when no local Roblox Studio install provides them (such as on Linux CI
	runners).

	Returns a directory suitable for `R_INTERFACE_ROBLOX_CONTENT` when fonts
	were fetched or reused from the temp cache, or `nil` when the emulated
	runtime should use the caller's environment or local Studio installation.
]]
local function ensureRobloxFonts(): string?
	local configured = process.env.R_INTERFACE_ROBLOX_CONTENT
	if configured and configured ~= "" then
		return nil
	end

	if hasLocalStudioFonts() then
		return nil
	end

	local contentDir = path.join(system.tmpdir(), "flipbook-roblox-content")
	local fontsDir = path.join(contentDir, "fonts")
	local sentinel = path.join(fontsDir, "families", "BuilderSans.json")

	if fs.exists(sentinel) then
		return tostring(contentDir)
	end

	local response = net.request(CLIENT_VERSION_URL, { method = "GET" })
	if not response.ok then
		error(`Failed to resolve Roblox Studio version for fonts ({response.status})`, 0)
	end

	local payload = json.asObject(json.deserialize(response.body))
	local versionUpload = if payload then payload.clientVersionUpload else nil
	if type(versionUpload) ~= "string" or versionUpload == "" then
		error("Roblox version response did not include clientVersionUpload", 0)
	end

	fs.createDirectory(fontsDir, { makeParents = true })
	fs.createDirectory(path.join(contentDir, "textures"), { makeParents = true })

	local zipPath = path.join(contentDir, `{versionUpload}-content-fonts.zip`)
	local downloadUrl = `https://setup.rbxcdn.com/{versionUpload}-content-fonts.zip`
	local download = process.run({
		"curl",
		"-fsSL",
		downloadUrl,
		"-o",
		tostring(zipPath),
	})
	if not download.ok then
		error(`Failed to download Roblox fonts from {downloadUrl}: {download.stderr}`, 0)
	end

	-- Roblox's content-fonts archive contains Windows-style leading backslash
	-- entries (`\`), which makes Info-ZIP `unzip` exit 2 even after extracting
	-- every font file. Check the extracted BuilderSans family manifest instead.
	local extract = process.run({
		"unzip",
		"-q",
		"-o",
		tostring(zipPath),
		"-d",
		tostring(fontsDir),
	})
	fs.remove(zipPath)

	if not fs.exists(sentinel) then
		error(`Failed to extract Roblox fonts to {fontsDir}: {extract.stderr}`, 0)
	end

	return tostring(contentDir)
end

return ensureRobloxFonts

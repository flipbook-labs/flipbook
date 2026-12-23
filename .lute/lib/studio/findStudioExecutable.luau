local fs = require("@std/fs")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")

local MAC_EXECUTABLE = "/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio"
local WINDOWS_EXECUTABLE_NAME = "RobloxStudioBeta.exe"

local function findMacExecutable(): string
	if not fs.exists(MAC_EXECUTABLE) then
		error(`Roblox Studio isn't installed at {MAC_EXECUTABLE}`)
	end
	return MAC_EXECUTABLE
end

--[[
	On Windows, Studio installs into a new folder under
	`%LOCALAPPDATA%\Roblox\Versions` on each update, and older folders can stay
	behind. The Studio program that was modified most recently is the current
	install.
]]
local function findWindowsExecutable(): string
	local localAppData = process.env.LOCALAPPDATA
	if not localAppData then
		error("LOCALAPPDATA isn't set, so Roblox Studio's install folder can't be found")
	end

	local versionsPath = path.join(localAppData, "Roblox", "Versions")
	local newestPath: string? = nil
	local newestModified = -math.huge
	for _, entry in fs.listDirectory(versionsPath) do
		local executablePath = path.join(versionsPath, entry.name, WINDOWS_EXECUTABLE_NAME)
		if entry.type == "dir" and fs.exists(executablePath) then
			local modified = fs.metadata(executablePath).modified:toSeconds()
			if modified > newestModified then
				newestModified = modified
				newestPath = tostring(executablePath)
			end
		end
	end

	if not newestPath then
		error(`no {WINDOWS_EXECUTABLE_NAME} found under {versionsPath}`)
	end
	return newestPath
end

--[[
	Returns the path to the Roblox Studio program, at the install locations
	that Roblox's Studio command-line docs give:
	https://create.roblox.com/docs/studio/cli
]]
local function findStudioExecutable(): string
	if system.macos then
		return findMacExecutable()
	elseif system.win32 then
		return findWindowsExecutable()
	else
		error(`Roblox Studio only runs on macOS and Windows, not {system.os}`)
	end
end

return findStudioExecutable

local defaultSettings = require("@root/UserSettings/defaultSettings")

type PathListValue = defaultSettings.PathListValue

local function getActiveDiscoveryPaths(defaultPaths: { string }, value: PathListValue): { string }
	local activePaths: { string } = {}
	local seen: { [string]: true } = {}

	for _, path in defaultPaths do
		if table.find(value.disabledDefaults, path) == nil and not seen[path] then
			seen[path] = true
			table.insert(activePaths, path)
		end
	end

	for _, entry in value.customPaths do
		if entry.enabled and not seen[entry.path] then
			seen[entry.path] = true
			table.insert(activePaths, entry.path)
		end
	end

	return activePaths
end

return getActiveDiscoveryPaths

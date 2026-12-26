local FlipbookStorage = require("@workspace/flipbook-storage/src")

local trim = require("@root/Common/trim")

local getInstanceFromPath = FlipbookStorage.getInstanceFromPath

export type ResolveDiscoveryRootsOptions = {
	includeRuntimeRoot: boolean?,
	runtimeRoot: Instance?,
	resolvePath: ((path: string) -> Instance?)?,
}

local function normalizePath(path: string): string
	local trimmed = trim(path)
	local withoutEdges = trimmed:gsub("^/+", ""):gsub("/+$", "")
	return withoutEdges
end

local function resolveDiscoveryRoots(paths: { string }, options: ResolveDiscoveryRootsOptions?): { Instance }
	local resolveOptions: ResolveDiscoveryRootsOptions = options or {}
	local resolvePath: (path: string) -> Instance? = if resolveOptions.resolvePath
		then resolveOptions.resolvePath
		else getInstanceFromPath

	local roots: { Instance } = {}
	local seen: { [Instance]: true } = {}

	local function addRoot(instance: Instance?)
		if instance and not seen[instance] then
			seen[instance] = true
			table.insert(roots, instance)
		end
	end

	for _, rawPath in paths do
		local normalized = normalizePath(rawPath)
		if normalized ~= "" then
			addRoot(resolvePath(normalized))
		end
	end

	if resolveOptions.includeRuntimeRoot then
		local runtimeRoot = if resolveOptions.runtimeRoot ~= nil
			then resolveOptions.runtimeRoot
			else script:FindFirstAncestor("Flipbook")
		addRoot(runtimeRoot)
	end

	return roots
end

return resolveDiscoveryRoots

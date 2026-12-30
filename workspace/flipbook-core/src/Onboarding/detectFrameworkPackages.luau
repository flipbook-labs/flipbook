local FlipbookStorage = require("@workspace/flipbook-storage/src")

local frameworks = require("@root/Onboarding/frameworks")
local types = require("@root/Onboarding/types")

local tryGetService = FlipbookStorage.tryGetService

type DetectedPackages = types.DetectedPackages
type FrameworkPackageSlot = types.FrameworkPackageSlot
type UiFramework = types.UiFramework

local PREFERRED_CONTAINERS = {
	"Packages",
	"SharedPackages",
	"DevPackages",
	"Modules",
	"Vendor",
}

local SKIPPED_ANCESTOR_NAMES: { [string]: boolean } = {
	_Index = true,
	RobloxPackages = true,
	FlipbookRuntime = true,
}

local function getDefaultSearchRoots(): { Instance }
	local roots: { Instance } = {}
	for _, serviceName in { "ReplicatedStorage", "StarterPlayer", "ServerScriptService" } do
		local service = tryGetService(serviceName)
		if service ~= nil then
			table.insert(roots, service)
		end
	end
	return roots
end

local function isUnderSkippedAncestor(instance: Instance, root: Instance): boolean
	local current: Instance? = instance.Parent
	while current ~= nil and current ~= root do
		if SKIPPED_ANCESTOR_NAMES[current.Name] then
			return true
		end
		current = current.Parent
	end
	return false
end

local function matchesSlot(name: string, slot: FrameworkPackageSlot): boolean
	local lowered = name:lower()
	for _, alias in slot.aliases do
		if lowered == alias then
			return true
		end
	end
	return false
end

local function findSlotInContainer(container: Instance, root: Instance, slot: FrameworkPackageSlot): ModuleScript?
	for _, child in container:GetChildren() do
		if child:IsA("ModuleScript") and matchesSlot(child.Name, slot) then
			return child
		end
	end

	for _, descendant in container:GetDescendants() do
		if
			descendant:IsA("ModuleScript")
			and matchesSlot(descendant.Name, slot)
			and not isUnderSkippedAncestor(descendant, root)
		then
			return descendant
		end
	end

	return nil
end

local function detectFrameworkPackages(framework: UiFramework, searchRoots: { Instance }?): DetectedPackages
	local definition = frameworks.get(framework)
	local detected: DetectedPackages = {}

	if #definition.packageSlots == 0 then
		return detected
	end

	local roots: { Instance } = if searchRoots ~= nil then searchRoots else getDefaultSearchRoots()

	for _, slot in definition.packageSlots do
		local found: ModuleScript? = nil

		-- Prefer top-level package folders (e.g. ReplicatedStorage.Packages)
		-- before scanning broader service descendants.
		for _, root in roots do
			for _, containerName in PREFERRED_CONTAINERS do
				local container = root:FindFirstChild(containerName)
				if container ~= nil then
					found = findSlotInContainer(container, root, slot)
					if found ~= nil then
						break
					end
				end
			end
			if found ~= nil then
				break
			end
		end

		if found == nil then
			for _, root in roots do
				found = findSlotInContainer(root, root, slot)
				if found ~= nil then
					break
				end
			end
		end

		detected[slot.key] = found
	end

	return detected
end

return detectFrameworkPackages

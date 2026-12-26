local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Sift = require("@pkg/Sift")

local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local getActiveDiscoveryPaths = require("@root/Storybook/getActiveDiscoveryPaths")
local resolveDiscoveryRoots = require("@root/Storybook/resolveDiscoveryRoots")
local trim = require("@root/Common/trim")

local BuildChannel = FlipbookRuntime.BuildChannel
local tryGetService = FlipbookStorage.tryGetService
local useEffect = React.useEffect
local useMemo = React.useMemo
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

local function findWatchTarget(rawPath: string): (Instance?, string?)
	local normalized = trim(rawPath):gsub("^/+", ""):gsub("/+$", "")
	if normalized == "" then
		return nil, nil
	end

	local parts = normalized:split("/")
	local serviceName = parts[1]
	local current = tryGetService(serviceName)
	if current == nil then
		return game, serviceName
	end

	for index = 2, #parts do
		local nextPart = parts[index]
		local child = current:FindFirstChild(nextPart)
		if child == nil then
			return current, nextPart
		end
		current = child
	end

	return nil, nil
end

local function useDiscoveryRoots(): { Instance }
	local userSettingsStore = useSignalState(UserSettingsStore.get)
	local userSettings = useSignalState(userSettingsStore.getStorage)
	local discoveryPaths = userSettings.discoveryPaths
	local activePaths = useMemo(function()
		return getActiveDiscoveryPaths(defaultSettings.discoveryPaths.defaultPaths, discoveryPaths)
	end, { discoveryPaths })
	local includeRuntimeRoot = FlipbookRuntime.getBuildInfo().channel == BuildChannel.Development

	local roots, setRoots = useState(function(): { Instance }
		return resolveDiscoveryRoots(activePaths, {
			includeRuntimeRoot = includeRuntimeRoot,
		})
	end)

	useEffect(function()
		local connections: { RBXScriptConnection } = {}

		local function clearConnections()
			for _, connection in connections do
				connection:Disconnect()
			end
			table.clear(connections)
		end

		local function refresh()
			clearConnections()

			local nextRoots = resolveDiscoveryRoots(activePaths, {
				includeRuntimeRoot = includeRuntimeRoot,
			})

			setRoots(function(prevRoots)
				if Sift.Array.equals(prevRoots, nextRoots) then
					return prevRoots
				end
				return nextRoots
			end)

			for _, root in nextRoots do
				if root.Parent ~= nil and root.Parent ~= game then
					table.insert(
						connections,
						root.AncestryChanged:Connect(function()
							refresh()
						end)
					)
				end
			end

			for _, path in activePaths do
				local ancestor, expectedName = findWatchTarget(path)
				if ancestor and expectedName then
					table.insert(
						connections,
						ancestor.ChildAdded:Connect(function(child)
							if child.Name == expectedName then
								refresh()
							end
						end)
					)
				end
			end
		end

		refresh()

		return clearConnections
	end, { activePaths, includeRuntimeRoot } :: { unknown })

	return roots
end

return useDiscoveryRoots

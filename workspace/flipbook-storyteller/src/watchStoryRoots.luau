local Storyteller = require("@pkg/Storyteller")

type LoadedStorybook = Storyteller.LoadedStorybook

--[[
	Calls `onChange` after anything that could change which Story modules are
	under a Storybook's story roots: a module added or removed, as a Rojo sync
	does, or a module renamed, as someone might do in Studio. Changes made
	together, such as a sync adding a folder of Stories, lead to one call,
	deferred with `task.defer` until they're done. By then, a removed module
	has left its parent.

	Returns a function that stops watching.
]]
local function watchStoryRoots(storybook: LoadedStorybook, onChange: () -> ()): () -> ()
	local connections: { RBXScriptConnection } = {}
	local nameConnections: { [ModuleScript]: RBXScriptConnection } = {}
	local isQueued = false
	local isStopped = false

	-- Story roots can overlap, so a module that leaves one may still be under
	-- another. Its name is watched until it's under none of them.
	local function unwatchRemovedModules()
		for module, connection in nameConnections do
			local isUnderStoryRoot = false
			for _, root in storybook.storyRoots do
				if root:IsAncestorOf(module) then
					isUnderStoryRoot = true
					break
				end
			end
			if not isUnderStoryRoot then
				connection:Disconnect()
				nameConnections[module] = nil
			end
		end
	end

	local function queueChange()
		if isQueued then
			return
		end
		isQueued = true
		task.defer(function()
			isQueued = false
			if not isStopped then
				unwatchRemovedModules()
				onChange()
			end
		end)
	end

	local function watchName(instance: Instance)
		if instance:IsA("ModuleScript") and not nameConnections[instance] then
			nameConnections[instance] = instance:GetPropertyChangedSignal("Name"):Connect(queueChange)
		end
	end

	for _, root in storybook.storyRoots do
		for _, descendant in root:QueryDescendants("ModuleScript") do
			watchName(descendant)
		end

		table.insert(
			connections,
			root.DescendantAdded:Connect(function(descendant)
				if not descendant:IsA("ModuleScript") then
					return
				end
				watchName(descendant)
				queueChange()
			end)
		)

		table.insert(
			connections,
			root.DescendantRemoving:Connect(function(descendant)
				if not descendant:IsA("ModuleScript") then
					return
				end
				queueChange()
			end)
		)
	end

	return function()
		isStopped = true
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, connection in nameConnections do
			connection:Disconnect()
		end
		table.clear(connections)
		table.clear(nameConnections)
	end
end

return watchStoryRoots

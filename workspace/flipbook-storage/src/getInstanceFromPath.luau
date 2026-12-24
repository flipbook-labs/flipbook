--[[
	Gets an instance based off the result of `getInstancePath`.

	Uses "/" instead of GetFullName()'s "." separator so stories and specs
	(such as Foo.story and Foo.spec) stay unambiguous.

	Returns `nil` if the instance is outside the DataModel or otherwise cannot
	be found.
]]

local tryGetService = require("@root/tryGetService")

local PATH_SEPARATOR = "/"

local function getInstanceFromPath(path: string): Instance?
	local parts = path:split(PATH_SEPARATOR)
	local serviceName = parts[1]

	if serviceName ~= nil then
		-- This function only works for instances in the DataModel, so the first
		-- path segment must resolve to a service.
		local current = tryGetService(serviceName)

		if current ~= nil then
			for i = 2, #parts do
				local found = current:FindFirstChild(parts[i])

				if found ~= nil then
					current = found
				else
					return nil
				end
			end

			return current
		end
	end

	return nil
end

return getInstanceFromPath

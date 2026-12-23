local React = require("@pkg/React")

local useEffect = React.useEffect
local useMemo = React.useMemo
local useState = React.useState

local function readSource(module: ModuleScript?): string?
	if not module then
		return nil
	end

	local ok, source = pcall(function()
		return module.Source
	end)
	if ok and typeof(source) == "string" and source ~= "" then
		return source
	end
	return nil
end

local function useModuleSource(module: ModuleScript?): string?
	local sourceVersion, setSourceVersion = useState(0)

	useEffect(function()
		if not module then
			return
		end

		local conn = module.Changed:Connect(function(property)
			if property == "Source" then
				setSourceVersion(function(version)
					return version + 1
				end)
			end
		end)

		return function()
			conn:Disconnect()
		end
	end, { module } :: { unknown })

	return useMemo(function()
		return readSource(module)
	end, { module, sourceVersion } :: { unknown })
end

return useModuleSource

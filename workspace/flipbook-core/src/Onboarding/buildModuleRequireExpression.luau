local LUAU_KEYWORDS: { [string]: boolean } = {
	["and"] = true,
	["break"] = true,
	["do"] = true,
	["else"] = true,
	["elseif"] = true,
	["end"] = true,
	["false"] = true,
	["for"] = true,
	["function"] = true,
	["if"] = true,
	["in"] = true,
	["local"] = true,
	["nil"] = true,
	["not"] = true,
	["or"] = true,
	["repeat"] = true,
	["return"] = true,
	["then"] = true,
	["true"] = true,
	["until"] = true,
	["while"] = true,
}

local function formatChildAccess(name: string): string
	if name:match("^[A-Za-z_][A-Za-z0-9_]*$") ~= nil and not LUAU_KEYWORDS[name] then
		return `.{name}`
	end
	return `[{string.format("%q", name)}]`
end

local function buildModuleRequireExpression(target: Instance): string
	local chain: { Instance } = {}
	local current: Instance? = target

	while current ~= nil and current ~= game do
		table.insert(chain, 1, current)
		current = current.Parent
	end

	if #chain == 0 then
		return "script"
	end

	local top = chain[1]
	local path: string
	if top.Parent == game then
		path = `game:GetService({string.format("%q", top.ClassName)})`
	else
		path = top.Name
	end

	for index = 2, #chain do
		path ..= formatChildAccess(chain[index].Name)
	end

	return path
end

return buildModuleRequireExpression

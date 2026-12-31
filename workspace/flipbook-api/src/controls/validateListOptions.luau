-- Mirrors StoryControlValue in ../types.luau.
local STORY_CONTROL_VALUE_TYPES = table.freeze({
	boolean = true,
	number = true,
	string = true,
	Color3 = true,
	DateTime = true,
	EnumItem = true,
	Instance = true,
})

local function isArray(tbl: { [unknown]: unknown }): boolean
	local count = 0
	for key in tbl do
		if typeof(key) ~= "number" or key < 1 or key % 1 ~= 0 then
			return false
		end
		count += 1
	end

	for index = 1, count do
		if tbl[index] == nil then
			return false
		end
	end

	return true
end

local function assertStoryControlValue(value: unknown, label: string)
	if not STORY_CONTROL_VALUE_TYPES[typeof(value)] then
		error(`expected {label} to be a valid control value, got {typeof(value)}`)
	end
end

local function validateListOptions(items: unknown, options: { tostring: unknown?, sort: unknown? }?)
	if typeof(items) ~= "table" then
		error(`expected items to be an array, got {typeof(items)}`)
	end

	local itemTable = items :: { [unknown]: unknown }
	if not isArray(itemTable) then
		error("expected items to be an array")
	end

	for index, item in itemTable :: { unknown } do
		assertStoryControlValue(item, `items[{index}]`)
	end

	if options ~= nil then
		if typeof(options) ~= "table" then
			error(`expected options to be a table, got {typeof(options)}`)
		end

		if options.tostring ~= nil and typeof(options.tostring) ~= "function" then
			error(`expected tostring to be a function, got {typeof(options.tostring)}`)
		end

		if options.sort ~= nil and typeof(options.sort) ~= "function" then
			error(`expected sort to be a function, got {typeof(options.sort)}`)
		end
	end
end

return {
	assertStoryControlValue = assertStoryControlValue,
	isArray = isArray,
	validateListOptions = validateListOptions,
}

local validateListOptions = require("./validateListOptions")

local function validateMultiDefault<T>(
	items: { T },
	options: {
		default: { T }?,
		tostring: ((item: T) -> string)?,
		sort: ((itemA: T, itemB: T) -> boolean)?,
	}?
)
	validateListOptions.validateListOptions(items, options)

	local defaultValues = if options then options.default else nil
	if defaultValues ~= nil then
		if
			typeof(defaultValues) ~= "table" or not validateListOptions.isArray(defaultValues :: { [unknown]: unknown })
		then
			error(`expected default to be an array, got {typeof(defaultValues)}`)
		end

		for index, value in defaultValues do
			validateListOptions.assertStoryControlValue(value, `default[{index}]`)
			if table.find(items, value) == nil then
				error(`default value "{value}" was not found in items`)
			end
		end
	end
end

return validateMultiDefault

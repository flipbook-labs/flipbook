local validateListOptions = require("./validateListOptions")

local function validateSingleDefault<T>(
	items: { T },
	options: {
		default: T?,
		tostring: ((item: T) -> string)?,
		sort: ((itemA: T, itemB: T) -> boolean)?,
	}?
)
	validateListOptions.validateListOptions(items, options)

	local defaultValue = if options then options.default else nil
	if defaultValue ~= nil then
		validateListOptions.assertStoryControlValue(defaultValue, "default")
		if table.find(items, defaultValue) == nil then
			error(`default value "{defaultValue}" was not found in items`)
		end
	end
end

return validateSingleDefault

local ControlType = require("../ControlType")
local types = require("../types")
local validateMultiDefault = require("./validateMultiDefault")

type MultiSelectControl<T> = types.MultiSelectControl<T>
type MultiSelectOptions<T> = types.MultiSelectOptions<T>

local function createMultiSelectControl<T>(items: { T }, options: MultiSelectOptions<T>?): MultiSelectControl<T>
	validateMultiDefault(items, if options then options.default else nil)

	return {
		type = ControlType.MultiSelect,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

return createMultiSelectControl

local ControlType = require("../ControlType")
local types = require("../types")
local validateSingleDefault = require("./validateSingleDefault")

type SelectControl<T> = types.SelectControl<T>
type SelectOptions<T> = types.SelectOptions<T>

local function createSelectControl<T>(items: { T }, options: SelectOptions<T>?): SelectControl<T>
	validateSingleDefault(items, if options then options.default else nil)

	return {
		type = ControlType.Select,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

return createSelectControl

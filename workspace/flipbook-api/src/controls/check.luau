local ControlType = require("../ControlType")
local types = require("../types")
local validateMultiDefault = require("./validateMultiDefault")

type CheckControl<T> = types.CheckControl<T>
type CheckOptions<T> = types.CheckOptions<T>

local function createCheckControl<T>(items: { T }, options: CheckOptions<T>?): CheckControl<T>
	validateMultiDefault(items, if options then options.default else nil)

	return {
		type = ControlType.Check,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

return createCheckControl

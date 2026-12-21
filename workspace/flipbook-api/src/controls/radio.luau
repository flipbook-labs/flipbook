local ControlType = require("../ControlType")
local types = require("../types")
local validateSingleDefault = require("./validateSingleDefault")

type RadioControl<T> = types.RadioControl<T>
type RadioOptions<T> = types.RadioOptions<T>

local function createRadioControl<T>(items: { T }, options: RadioOptions<T>?): RadioControl<T>
	validateSingleDefault(items, if options then options.default else nil)

	return {
		type = ControlType.Radio,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

return createRadioControl

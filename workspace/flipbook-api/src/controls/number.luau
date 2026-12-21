local ControlType = require("../ControlType")
local types = require("../types")
local validateNumberControl = require("./validateNumberControl")

type NumberControl = types.NumberControl
type NumberOptions = types.NumberOptions

local function createNumberControl(default: number?, options: NumberOptions?): NumberControl
	local range = if options then options.range else nil
	local step = if options then options.step else nil
	validateNumberControl(default, range, step)

	return {
		type = ControlType.Number,
		default = default,
		range = range,
		step = step,
	}
end

return createNumberControl

local ControlType = require("../ControlType")
local types = require("../types")
local validateNumberControl = require("./validateNumberControl")

type SliderControl = types.SliderControl
type SliderOptions = types.SliderOptions

local function createSliderControl(default: number?, options: SliderOptions?): SliderControl
	local range = if options then options.range else nil
	local step = if options then options.step else nil
	validateNumberControl(default, range, step)

	return {
		type = ControlType.Slider,
		default = default,
		range = range,
		step = step,
	}
end

return createSliderControl

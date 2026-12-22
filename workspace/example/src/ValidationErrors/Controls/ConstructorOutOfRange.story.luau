--!nocheck
local Storyteller = require("@pkg/Storyteller")

return {
	controls = {
		volume = Storyteller.createSliderControl(-5, NumberRange.new(0, 10)),
	},
	story = function()
		return Instance.new("Frame")
	end,
}

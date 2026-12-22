--!nocheck
return {
	controls = {
		count = {
			type = "Number",
			default = -10,
			range = NumberRange.new(0, 100),
		},
	},
	story = function()
		return Instance.new("Frame")
	end,
}

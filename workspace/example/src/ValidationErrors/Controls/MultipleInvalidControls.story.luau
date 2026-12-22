--!nocheck
return {
	controls = {
		tint = {
			type = "Color",
			default = "red",
		},
		count = {
			type = "Number",
			range = { 0, 100 },
		},
		enabled = {
			type = "Boolean",
			default = "yes",
		},
	},
	story = function()
		return Instance.new("Frame")
	end,
}

--!nocheck
return {
	controls = {
		size = {
			type = "Select",
			items = { "Small", "Large" },
			default = "XL",
		},
	},
	story = function()
		return Instance.new("Frame")
	end,
}

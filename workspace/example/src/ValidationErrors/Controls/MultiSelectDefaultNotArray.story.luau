--!nocheck
return {
	controls = {
		tags = {
			type = "MultiSelect",
			items = { "A", "B" },
			default = "A",
		},
	},
	story = function()
		return Instance.new("Frame")
	end,
}

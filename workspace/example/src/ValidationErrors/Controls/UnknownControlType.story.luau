--!nocheck
return {
	controls = {
		size = {
			type = "Dropdown",
			items = { "Small", "Large" },
		},
	},
	story = function()
		return Instance.new("Frame")
	end,
}

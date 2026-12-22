--!nocheck
return {
	controls = {
		size = {
			type = "Select",
			items = { "Small", {} },
		},
	},
	story = function()
		return Instance.new("Frame")
	end,
}

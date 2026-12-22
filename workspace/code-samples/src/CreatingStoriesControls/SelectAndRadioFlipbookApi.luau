local Flipbook = require("@pkg/Flipbook")

local controls = {
	size = Flipbook.select({ "Small", "Medium", "Large" }, {
		default = "Medium",
	}),
	alignment = Flipbook.radio({ "Left", "Center", "Right" }),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

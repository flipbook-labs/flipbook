local Flipbook = require("@flipbook")

local controls = {
	theme = Flipbook.select({ "Dark", "Light" }),
	size = Flipbook.select({ "Small", "Medium", "Large" }, {
		default = "Medium",
	}),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

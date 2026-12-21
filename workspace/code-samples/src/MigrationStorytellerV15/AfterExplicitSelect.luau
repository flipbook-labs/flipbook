local Flipbook = require("@flipbook")

local controls = {
	size = Flipbook.select({ "Small", "Medium", "Large" }, {
		default = "Small",
	}),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

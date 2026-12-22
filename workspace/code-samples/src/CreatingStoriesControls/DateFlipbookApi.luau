local Flipbook = require("@pkg/Flipbook")

local controls = {
	publishedAt = Flipbook.date(),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

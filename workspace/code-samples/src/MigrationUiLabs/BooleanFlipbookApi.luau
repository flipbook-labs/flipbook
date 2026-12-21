local Flipbook = require("@flipbook")

local controls = {
	isVisible = Flipbook.boolean(true),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

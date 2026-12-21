local Flipbook = require("@flipbook")

local controls = {
	frameColor = Flipbook.color(Color3.new(1, 1, 1)),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

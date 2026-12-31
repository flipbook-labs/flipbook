local Flipbook = require("@pkg/Flipbook")

local controls = {
	opacity = Flipbook.slider(1, {
		range = NumberRange.new(0, 1),
		step = 0.01,
	}),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

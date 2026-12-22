local Flipbook = require("@pkg/Flipbook")

local controls = {
	count = Flipbook.number(0, {
		range = NumberRange.new(0, 100),
		step = 1,
	}),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

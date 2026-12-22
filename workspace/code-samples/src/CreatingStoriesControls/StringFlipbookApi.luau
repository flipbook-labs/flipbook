local Flipbook = require("@pkg/Flipbook")

local controls = {
	label = Flipbook.string("Click Me"),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

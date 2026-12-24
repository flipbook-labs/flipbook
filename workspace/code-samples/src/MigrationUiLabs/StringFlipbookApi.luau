local Flipbook = require("@pkg/Flipbook")

local controls = {
	greeting = Flipbook.string("Hello, World!"),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

local Flipbook = require("@pkg/Flipbook")

local controls = {
	isDisabled = Flipbook.boolean(false),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

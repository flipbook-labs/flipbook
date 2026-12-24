local Flipbook = require("@pkg/Flipbook")

local controls = {
	tags = Flipbook.multiSelect({ "New", "Featured", "Sale" }, {
		default = { "New" },
	}),
	options = Flipbook.check({ "Bold", "Italic", "Underline" }),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

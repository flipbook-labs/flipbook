local Flipbook = require("@pkg/Flipbook")

local controls: Flipbook.StoryControlsSchema = {
	label = Flipbook.string("Hello"),
	count = Flipbook.number(5),
	isVisible = Flipbook.boolean(true),
	size = Flipbook.select({ "Small", "Medium", "Large" }, {
		default = "Small",
	}),
	alignment = Flipbook.select({ "Left", "Center", "Right" }, {
		default = "Left",
	}),
}

return Flipbook.story({
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
})

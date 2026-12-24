local Flipbook = require("@pkg/Flipbook")

local controls: Flipbook.StoryControlsSchema = {
	label = Flipbook.string("Click Me"),
	isDisabled = Flipbook.boolean(false),
	size = Flipbook.select({ "Small", "Medium", "Large" }, {
		default = "Medium",
	}),
}

return Flipbook.story({
	controls = controls,
	story = function(_props)
		return Instance.new("TextButton")
	end,
})

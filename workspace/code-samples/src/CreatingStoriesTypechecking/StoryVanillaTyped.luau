local Flipbook = require("@flipbook")

return Flipbook.story({
	summary = "A basic button component.",
	story = function(_props)
		local button = Instance.new("TextButton")
		button.Text = "Click Me"
		return button
	end,
})

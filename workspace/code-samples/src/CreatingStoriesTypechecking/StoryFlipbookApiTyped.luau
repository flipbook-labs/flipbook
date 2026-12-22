local Flipbook = require("@pkg/Flipbook")

return Flipbook.story({
	summary = "A basic button component.",
	controls = {
		label = Flipbook.string("Click Me"),
		isDisabled = Flipbook.boolean(false),
	},
	story = function(props)
		local button = Instance.new("TextButton")
		button.Text = props.controls.label
		button.Active = not props.controls.isDisabled
		return button
	end,
})

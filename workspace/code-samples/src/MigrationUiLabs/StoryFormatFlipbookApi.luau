local Flipbook = require("@pkg/Flipbook")

return Flipbook.story({
	controls = {
		greeting = Flipbook.string("Hello, World!"),
		isVisible = Flipbook.boolean(true),
	},
	story = function(props)
		local label = Instance.new("TextLabel")
		label.Text = props.controls.greeting
		label.Visible = props.controls.isVisible
		return label
	end,
})

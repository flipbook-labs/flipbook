local Flipbook = require("@pkg/Flipbook")
local React = require("@pkg/React")

local ReactButtonTypedControls = require("./ReactButtonTypedControls")

return Flipbook.story({
	controls = {
		text = Flipbook.string("Click Me"),
		fontSize = Flipbook.slider(16, {
			range = NumberRange.new(8, 32),
			step = 1,
		}),
		textColor = Flipbook.color(Color3.fromRGB(50, 50, 50)),
		isDisabled = Flipbook.boolean(false),
		size = Flipbook.select({ "Small", "Medium", "Large" }, {
			default = "Medium",
		}),
	},
	story = function(props)
		return React.createElement(ReactButtonTypedControls, {
			text = props.controls.text,
			fontSize = props.controls.fontSize,
			textColor = props.controls.textColor,
			isDisabled = props.controls.isDisabled,
			size = props.controls.size,
			onActivated = function()
				print("clicked!")
			end,
		})
	end,
})

local Flipbook = require("@pkg/Flipbook")
local React = require("@pkg/React")

local ReactButtonControls = require("./ReactButtonControls")

return Flipbook.story({
	controls = {
		text = "Click Me",
		isDisabled = false,
	},
	story = function(props)
		return React.createElement(ReactButtonControls, {
			text = props.controls.text,
			isDisabled = props.controls.isDisabled,
			onActivated = function()
				print("clicked!")
			end,
		})
	end,
})

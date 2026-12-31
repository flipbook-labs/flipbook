local Flipbook = require("@pkg/Flipbook")
local React = require("@pkg/React")

local ReactButton = require("./ReactButton")

return Flipbook.story({
	story = function()
		return React.createElement(ReactButton, {
			text = "Click Me",
			onActivated = function()
				print("click")
			end,
		})
	end,
})

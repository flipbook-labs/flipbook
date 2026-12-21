local Flipbook = require("@flipbook")

local FusionButton = require("./FusionButton")

return Flipbook.story({
	story = function()
		return FusionButton({
			text = "Click Me",
			onActivated = function()
				print("click")
			end,
		})
	end,
})

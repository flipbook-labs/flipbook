local Flipbook = require("@pkg/Flipbook")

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

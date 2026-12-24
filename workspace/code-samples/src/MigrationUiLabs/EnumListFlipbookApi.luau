local Flipbook = require("@pkg/Flipbook")

local labels: { [number]: string } = {
	[500] = "Mobile",
	[1000] = "Tablet",
	[1500] = "Desktop",
}

local controls = {
	windowSize = Flipbook.select({ 500, 1000, 1500 }, {
		default = 500,
		tostring = function(value)
			return labels[value] or tostring(value)
		end,
	}),
}

local story = {
	controls = controls,
	story = function(_props)
		return Instance.new("TextLabel")
	end,
}

return story

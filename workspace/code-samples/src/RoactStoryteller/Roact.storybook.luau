local Flipbook = require("@pkg/Flipbook")
local Roact = require("@pkg/Roact")

return Flipbook.storybook({
	name = "Roact (Typed)",
	storyRoots = {
		script.Parent,
	},
	packages = {
		Roact = Roact,
	},
})

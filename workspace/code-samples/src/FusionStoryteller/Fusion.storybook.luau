local Flipbook = require("@flipbook")
local Fusion = require("@pkg/Fusion")

return Flipbook.storybook({
	name = "Fusion (Typed)",
	storyRoots = {
		script.Parent,
	},
	packages = {
		Fusion = Fusion,
	},
})

local Flipbook = require("@pkg/Flipbook")

return Flipbook.storybook({
	storyRoots = {
		script.Parent.Components,
	},
})

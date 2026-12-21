local Flipbook = require("@flipbook")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

return Flipbook.storybook({
	name = "React (Typed)",
	storyRoots = {
		script.Parent,
	},
	packages = {
		React = React,
		ReactRoblox = ReactRoblox,
	},
})

local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local StoryMeta = require("./StoryMeta")

type LoadedStory = Storyteller.LoadedStory<unknown>

return {
	summary = "Displays the title and summary metadata for a loaded story",
	story = function()
		local story: LoadedStory = {
			id = "Button",
			name = "Button",
			summary = "A clickable button supporting primary, secondary, and disabled states.",
			source = script,
			storybook = {
				name = "Storybook",
				source = script,
				storyRoots = {},
			},
			story = function()
				return Instance.new("Frame")
			end,
		}

		return React.createElement(StoryMeta, {
			story = story,
		})
	end,
}

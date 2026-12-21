local StepKind = require("@root/Enums/StepKind")
local types = require("@root/types")

type Journey = types.Journey

local journey: Journey = {
	id = "open-story",
	name = "Open a Story from the sidebar",
	targetId = "flipbook",
	steps = {
		{
			id = "open-1",
			time = 0.5,
			kind = StepKind.Click,
			label = 'Click "Example Storybook"',
			target = {
				text = "Example Storybook",
			},
		},
		{
			id = "open-2",
			time = 1.6,
			kind = StepKind.Click,
			label = 'Click "Functional"',
			target = {
				text = "Functional",
			},
		},
		{
			id = "open-3",
			time = 2.8,
			kind = StepKind.AssertVisible,
			label = 'Expect "Functional Story"',
			target = {
				text = "Functional Story",
				className = "TextLabel",
			},
		},
		{
			id = "open-4",
			time = 3.4,
			kind = StepKind.AssertGone,
			label = 'Gone "Select a story..."',
			target = {
				text = "Select a story to preview it",
			},
		},
	},
}

return journey

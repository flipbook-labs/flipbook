local StepKind = require("@root/Enums/StepKind")
local types = require("@root/types")

type Journey = types.Journey

local journey: Journey = {
	id = "change-control",
	name = "Change a control and see Story update",
	targetId = "flipbook",
	steps = {
		{
			id = "ctrl-1",
			time = 0.4,
			kind = StepKind.Click,
			label = 'Click "Example Storybook"',
			target = {
				text = "Example Storybook",
			},
		},
		{
			id = "ctrl-2",
			time = 1.4,
			kind = StepKind.Click,
			label = 'Click "Functional"',
			target = {
				text = "Functional",
			},
		},
		{
			id = "ctrl-3",
			time = 2.4,
			kind = StepKind.AssertVisible,
			label = 'Expect "Functional Story"',
			target = {
				text = "Functional Story",
				className = "TextLabel",
			},
		},
		{
			id = "ctrl-4",
			time = 3.2,
			kind = StepKind.Type,
			label = 'Type "Hello from a journey"',
			target = {
				placeholder = "Enter text...",
			},
			value = "Hello from a journey",
		},
		{
			id = "ctrl-5",
			time = 4.5,
			kind = StepKind.AssertVisible,
			label = 'Expect "Hello from a journey"',
			target = {
				text = "Hello from a journey",
				className = "TextLabel",
			},
		},
	},
}

return journey

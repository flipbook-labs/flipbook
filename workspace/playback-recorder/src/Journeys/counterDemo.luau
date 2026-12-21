local StepKind = require("@root/Enums/StepKind")
local types = require("@root/types")

type Journey = types.Journey

local journey: Journey = {
	id = "counter-demo",
	name = "Counter demo (clicks, typing, and action)",
	targetId = "counter-demo",
	steps = {
		{
			id = "cnt-1",
			time = 0.4,
			kind = StepKind.Click,
			label = 'Click "Increment"',
			target = {
				text = "Increment",
			},
		},
		{
			id = "cnt-2",
			time = 1.2,
			kind = StepKind.Click,
			label = 'Click "Increment"',
			target = {
				text = "Increment",
			},
		},
		{
			id = "cnt-3",
			time = 2.0,
			kind = StepKind.AssertVisible,
			label = 'Expect "Count: 2"',
			target = {
				text = "Count: 2",
				className = "TextLabel",
			},
		},
		{
			id = "cnt-4",
			time = 2.8,
			kind = StepKind.Type,
			label = 'Type "My Counter"',
			target = {
				placeholder = "Rename counter...",
			},
			value = "My Counter",
		},
		{
			id = "cnt-5",
			time = 3.8,
			kind = StepKind.Action,
			label = "Set Count (10)",
			actionName = "setCount",
			actionArgs = {
				value = "10",
			},
		},
		{
			id = "cnt-6",
			time = 4.6,
			kind = StepKind.AssertVisible,
			label = 'Expect "Count: 10"',
			target = {
				text = "Count: 10",
				className = "TextLabel",
			},
		},
	},
}

return journey

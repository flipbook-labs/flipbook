local StepKind = require("@root/Enums/StepKind")
local types = require("@root/types")

type Journey = types.Journey

local journey: Journey = {
	id = "search-sidebar",
	name = "Search the sidebar and open the match",
	targetId = "flipbook",
	steps = {
		{
			id = "search-1",
			time = 0.4,
			kind = StepKind.Type,
			label = 'Search "Functional"',
			target = {
				placeholder = "Search...",
			},
			value = "Functional",
		},
		{
			id = "search-2",
			time = 1.6,
			kind = StepKind.Click,
			label = 'Click "Functional"',
			target = {
				text = "Functional",
			},
		},
		{
			id = "search-3",
			time = 2.8,
			kind = StepKind.AssertVisible,
			label = 'Expect "Functional Story"',
			target = {
				text = "Functional Story",
				className = "TextLabel",
			},
		},
		{
			id = "search-4",
			time = 3.4,
			kind = StepKind.AssertGone,
			label = 'Gone "FlipbookCore"',
			target = {
				text = "FlipbookCore",
			},
		},
	},
}

return journey

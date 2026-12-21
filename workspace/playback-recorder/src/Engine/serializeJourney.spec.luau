local JestGlobals = require("@pkg/JestGlobals")

local StepKind = require("@root/Enums/StepKind")
local serializeJourney = require("@root/Engine/serializeJourney")
local types = require("@root/types")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

type Journey = types.Journey

describe("serializeJourney", function()
	test("sorts steps by timestamp and serializes selectors and custom action args", function()
		local journey: Journey = {
			id = "sample",
			name = "Sample journey",
			targetId = "flipbook",
			viewport = {
				width = 800,
				height = 600,
			},
			steps = {
				{
					id = "step-2",
					time = 2.5,
					kind = StepKind.Click,
					label = 'Click "Go"',
					target = {
						text = "Go",
					},
				},
				{
					id = "step-1",
					time = 0.5,
					kind = StepKind.Action,
					label = "Add Storybook",
					actionName = "addStorybook",
					actionArgs = {
						name = "Demo",
						storyName = "Demo.story",
					},
				},
			},
		}

		local source = serializeJourney(journey)
		local actionPos = source:find('actionName = "addStorybook"', 1, true)
		local clickPos = source:find('text = "Go"', 1, true)

		expect(actionPos).never.toBeNil()
		expect(clickPos).never.toBeNil()
		expect((actionPos :: number) < (clickPos :: number)).toBe(true)
		local hasStoryName = source:find('storyName = "Demo.story",', 1, true) ~= nil
		local hasWidth = source:find("width = 800,", 1, true) ~= nil
		expect(hasStoryName).toBe(true)
		expect(hasWidth).toBe(true)
	end)
end)

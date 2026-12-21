local JestGlobals = require("@pkg/JestGlobals")

local Flipbook = require("@root")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("Flipbook companion API controls", function()
	test("builds primitive controls as plain Storyteller-compatible tables", function()
		expect(Flipbook.boolean(true)).toEqual({
			type = "Boolean",
			default = true,
		})
		expect(Flipbook.string("hello")).toEqual({
			type = "String",
			default = "hello",
		})
		expect(Flipbook.number(5, {
			range = NumberRange.new(0, 10),
			step = 1,
		})).toEqual({
			type = "Number",
			default = 5,
			range = NumberRange.new(0, 10),
			step = 1,
		})
		expect(Flipbook.slider(2, { step = 0.5 })).toEqual({
			type = "Slider",
			default = 2,
			range = nil,
			step = 0.5,
		})
	end)

	test("validates number bounds and list defaults", function()
		expect(function()
			Flipbook.number(20, { range = NumberRange.new(0, 10) })
		end).toThrow()

		expect(function()
			Flipbook.select({ "A", "B" }, { default = "C" })
		end).toThrow()

		expect(function()
			Flipbook.check({ "A", "B" }, { default = { "A", "C" } })
		end).toThrow()
	end)

	test("identity helpers return definitions unchanged", function()
		local rawStory = {
			summary = "Example",
			story = function()
				return nil
			end,
		}
		local rawStorybook = {
			name = "UI",
			storyRoots = {},
		}
		local rawJourney = function() end

		expect(Flipbook.story(rawStory)).toBe(rawStory)
		expect(Flipbook.storybook(rawStorybook)).toBe(rawStorybook)
		expect(Flipbook.journey(rawJourney)).toBe(rawJourney)
	end)
end)

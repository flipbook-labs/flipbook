local JestGlobals = require("@pkg/JestGlobals")

local parseStoryError = require("./parseStoryError")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("parseStoryError", function()
	test("strips [string ...]:line prefixes from single-line errors", function()
		local parsed = parseStoryError('[string "ReplicatedStorage.Foo.story"]:5: Invalid Slider control')

		expect(parsed.summary).toBe("Invalid Slider control")
		expect(parsed.stackTrace).toBeNil()
		expect(parsed.stackLineCount).toBe(0)
	end)

	test("strips path:line prefixes while preserving multiline validation summaries", function()
		local message = table.concat({
			"PluginDebugService.Flipbook.Storyteller:12: Invalid controls schema:",
			'- control "count" (Number): "range" must be NumberRange, got table',
			'- control "tint" (Color): "default" must be Color3, got string',
		}, "\n")

		local parsed = parseStoryError(message)

		expect(parsed.summary).toBe(table.concat({
			"Invalid controls schema:",
			'- control "count" (Number): "range" must be NumberRange, got table',
			'- control "tint" (Color): "default" must be Color3, got string',
		}, "\n"))
		expect(parsed.stackTrace).toBeNil()
		expect(parsed.stackLineCount).toBe(0)
	end)

	test("splits stack frames out of the summary and counts non-empty frames", function()
		local message = table.concat({
			'[string "PluginDebugService.Flipbook.createSliderControl"]:15: Invalid Slider control',
			'[string "ReplicatedStorage.Slider.story"]:3',
			"",
			"PluginDebugService.Flipbook.ModuleLoader:113 function load",
		}, "\n")

		local parsed = parseStoryError(message)

		expect(parsed.summary).toBe("Invalid Slider control")
		expect(parsed.stackTrace).toBe(table.concat({
			'[string "ReplicatedStorage.Slider.story"]:3',
			"PluginDebugService.Flipbook.ModuleLoader:113 function load",
		}, "\n"))
		expect(parsed.stackLineCount).toBe(2)
	end)
end)

local JestGlobals = require("@pkg/JestGlobals")

local parseStoryError = require("./parseStoryError")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("parseStoryError", function()
	test("preserves user file and line prefixes on single-line errors", function()
		local message = '[string "ReplicatedStorage.Foo.story"]:5: Invalid Slider control'
		local parsed = parseStoryError(message)

		expect(parsed.summary).toBe(message)
		expect(parsed.stackTrace).toBeNil()
	end)

	test("strips internal Storyteller prefixes from single-line errors", function()
		local parsed = parseStoryError(
			'[string "PluginDebugService.Flipbook.Packages.Storyteller.createSliderControl"]:15: Invalid Slider control'
		)

		expect(parsed.summary).toBe("Invalid Slider control")
		expect(parsed.stackTrace).toBeNil()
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
	end)

	test("splits stack frames out of the summary", function()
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
	end)
end)

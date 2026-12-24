local JestGlobals = require("@pkg/JestGlobals")

local locateErrorInSource = require("./locateErrorInSource")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

describe("locateErrorInSource", function()
	test("finds explicit line numbers from ModuleLoader error messages", function()
		local source = table.concat({
			"local Storyteller = require('@pkg/Storyteller')",
			"",
			"return {",
			"\tcontrols = {",
			"\t\tvolume = Storyteller.createSliderControl(-5, NumberRange.new(0, 10)),",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'[string "ReplicatedStorage.Stories.Slider.story"]:5: Invalid Slider control: default value "-5" must be a number within the range [0, 10]',
			"Slider.story",
			"ReplicatedStorage.Stories.Slider.story"
		)

		expect(result.firstLine).toBe(5)
		expect(result.lines[5]).toBe(true)
	end)

	test("matches the story frame from a stack trace even when a helper module threw", function()
		local source = table.concat({
			"local helper = require('./helper')",
			"return {",
			"\tstory = function()",
			"\t\treturn helper.build()",
			"\tend,",
			"}",
		}, "\n")

		local err = table.concat({
			'[string "ReplicatedStorage.helper"]:12: attempt to index nil',
			"Stack Begin",
			"Script 'ReplicatedStorage.helper', Line 12",
			"Script 'ReplicatedStorage.MyButton.story', Line 4",
			"Stack End",
		}, "\n")

		local result = locateErrorInSource(source, err, "MyButton.story", "ReplicatedStorage.MyButton.story")

		expect(result.firstLine).toBe(4)
		expect(result.lines[4]).toBe(true)
		expect(result.lines[12]).toBeNil()
	end)

	test("ignores internal PluginDebugService stack frames and uses validation hints", function()
		local source = table.concat({
			"return {",
			"\tcontrols = {",
			"\t\tcount = {",
			'\t\t\ttype = "Number",',
			"\t\t\tdefault = -10,",
			"\t\t\trange = NumberRange.new(0, 100),",
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'PluginDebugService.user_Flipbook.rbxm.Flipbook.Packages._Index.flipbook-labs_storyteller@1.18.1.storyteller.dist.controls.migrateControlsSchema:58: Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
			"OutOfRange.story"
		)

		expect(result.firstLine).toBe(5)
		expect(result.lines[5]).toBe(true)
	end)

	test("highlights multiple invalid controls from a bulleted schema error", function()
		local source = table.concat({
			"return {",
			"\tcontrols = {",
			"\t\ttint = {",
			'\t\t\ttype = "Color",',
			'\t\t\tdefault = "red",',
			"\t\t},",
			"\t\tcount = {",
			'\t\t\ttype = "Number",',
			"\t\t\trange = { 0, 100 },",
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local err = table.concat({
			"Invalid controls schema: ",
			'- control "count" (Number): "range" must be NumberRange, got table',
			'- control "tint" (Color): "default" must be Color3, got string',
		}, "\n")

		local result = locateErrorInSource(source, err, "Multiple.story")

		expect(result.firstLine).toBe(5)
		expect(result.lines[5]).toBe(true)
		expect(result.lines[9]).toBe(true)
	end)

	test("highlights the control key when a required control field is missing", function()
		local source = table.concat({
			"return {",
			"\tcontrols = {",
			"\t\tsize = {",
			'\t\t\ttype = "Select",',
			'\t\t\tdefault = "Small",',
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Invalid controls schema: control "size" (Select): missing required field "items" (expected an array)',
			"MissingItems.story"
		)

		expect(result.firstLine).toBe(3)
		expect(result.lines[3]).toBe(true)
	end)

	test("keeps the highlight on a control's key when its value is a variable", function()
		local source = table.concat({
			"local countControl = Storyteller.createNumberControl(-10, NumberRange.new(0, 100))",
			"",
			"return {",
			"\tcontrols = {",
			"\t\tcount = countControl,",
			"\t\tvolume = {",
			'\t\t\ttype = "Number",',
			"\t\t\tdefault = 5,",
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
			"Variable.story"
		)

		expect(result.firstLine).toBe(5)
		expect(result.lines[5]).toBe(true)
		expect(result.lines[8]).toBeNil()
	end)

	test("highlights a bad field inside a specific story group entry", function()
		local source = table.concat({
			"return {",
			"\tstories = {",
			"\t\t{",
			'\t\t\tname = "BadProps",',
			'\t\t\tprops = "not a dict",',
			"\t\t\tstory = function() end,",
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Story "BadProps" is malformed. Check the source of ReplicatedStorage.Group.story and make sure its properties are correct. Error: "props" must be a dictionary with string keys, got string',
			"Group.story"
		)

		expect(result.firstLine).toBe(5)
		expect(result.lines[5]).toBe(true)
	end)

	test("highlights a bad field inside an unnamed story group entry by index", function()
		local source = table.concat({
			"return {",
			"\tstories = {",
			"\t\t{",
			"\t\t\tstory = function() end,",
			"\t\t},",
			"\t\t{",
			'\t\t\tprops = "bad",',
			"\t\t\tstory = function() end,",
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Story at index 2 is malformed. Check the source of ReplicatedStorage.Group.story and make sure its properties are correct. Error: "props" must be a dictionary with string keys, got string',
			"Group.story"
		)

		expect(result.firstLine).toBe(7)
		expect(result.lines[7]).toBe(true)
	end)

	test(
		"highlights the entry opening line instead of a sibling field when a named entry is missing a required field",
		function()
			local source = table.concat({
				"return {",
				"\tstories = {",
				"\t\t{",
				'\t\t\tname = "A",',
				"\t\t\tstory = function() end,",
				"\t\t},",
				"\t\t{",
				'\t\t\tname = "B",',
				"\t\t},",
				"\t},",
				"}",
			}, "\n")

			local result = locateErrorInSource(
				source,
				'Story "B" is malformed. Check the source of ReplicatedStorage.Group.story and make sure its properties are correct. Error: missing required field "story"',
				"Group.story"
			)

			expect(result.firstLine).toBe(7)
			expect(result.lines[7]).toBe(true)
			expect(result.lines[5]).toBeNil()
		end
	)

	test("highlights the return statement when a top-level required field is missing", function()
		local source = table.concat({
			"return {",
			'\tname = "Forgot Story",',
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Story is malformed. Check the source of ReplicatedStorage.Missing.story and make sure its properties are correct. Error: missing required field "story" (or "stories" for a story group)',
			"Missing.story"
		)

		expect(result.firstLine).toBe(1)
		expect(result.lines[1]).toBe(true)
	end)

	test("highlights the offending item in a multi-line storybook storyRoots array", function()
		local source = table.concat({
			"return {",
			'\tname = "Broken Storybook: Bad storyRoots Item",',
			"\tstoryRoots = {",
			"\t\tscript.Parent,",
			'\t\t"not-an-instance",',
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'failed to load storybook ReplicatedStorage.InvalidStoryRootsItem.storybook: "storyRoots[2]" must be Instance, got string',
			"InvalidStoryRootsItem.storybook"
		)

		expect(result.firstLine).toBe(5)
		expect(result.lines[5]).toBe(true)
		expect(result.lines[3]).toBeNil()
	end)

	test("highlights the return statement when a storybook is missing storyRoots", function()
		local source = table.concat({
			"return {",
			'\tname = "Broken Storybook: Missing storyRoots",',
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'failed to load storybook ReplicatedStorage.MissingStoryRoots.storybook: missing required field "storyRoots" (expected an array of Instance)',
			"MissingStoryRoots.storybook"
		)

		expect(result.firstLine).toBe(1)
		expect(result.lines[1]).toBe(true)
	end)

	test("highlights the field line when an indexed array error is on a single line", function()
		local source = table.concat({
			"return {",
			"\tcontrols = {",
			"\t\tsize = {",
			'\t\t\ttype = "Select",',
			'\t\t\titems = { "Small", {} },',
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Invalid controls schema: control "size" (Select): "items[2]" must be string, got table',
			"InvalidSelectItem.story"
		)

		expect(result.firstLine).toBe(5)
		expect(result.lines[5]).toBe(true)
	end)

	test("does not highlight a line number that belongs to another module", function()
		local source = table.concat({
			"return {",
			"\tname = 'Demo',",
			"\tstory = function()",
			"\t\treturn Instance.new('Frame')",
			"\tend,",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'[string "ReplicatedStorage.OtherHelper"]:3: attempt to index nil',
			"Demo.story",
			"ReplicatedStorage.Demo.story"
		)

		expect(result).toEqual({
			lines = {},
			firstLine = nil,
		})
	end)

	test("finds bare path:line errors when module names contain spaces", function()
		local source = table.concat({
			"return {",
			"\tstory = function()",
			"\t\treturn (",
			"\tend,",
			"}",
		}, "\n")

		for _, errorMessage in
			{
				"ReplicatedStorage.My Button.story:3: Expected ')'",
				"Failed to load story ReplicatedStorage.My Button.story. Error: ReplicatedStorage.My Button.story:3: Expected ')'",
			}
		do
			local result =
				locateErrorInSource(source, errorMessage, "My Button.story", "ReplicatedStorage.My Button.story")

			expect(result.firstLine).toBe(3)
			expect(result.lines[3]).toBe(true)
		end
	end)

	test("does not match another module whose name merely ends with the current module name", function()
		local source = table.concat({
			"return {",
			"\tname = 'Demo',",
			"\tstory = function()",
			"\t\treturn Instance.new('Frame')",
			"\tend,",
			"}",
		}, "\n")

		for _, errorMessage in
			{
				'[string "ReplicatedStorage.OtherDemo.story"]:3: attempt to index nil',
				"Script 'ReplicatedStorage.OtherDemo.story', Line 3",
				"ReplicatedStorage.OtherDemo.story:3: attempt to index nil",
			}
		do
			expect(locateErrorInSource(source, errorMessage, "Demo.story", "ReplicatedStorage.Demo.story")).toEqual({
				lines = {},
				firstLine = nil,
			})
		end
	end)

	test("skips highlighting an ambiguous control defined in both group defaults and a story entry", function()
		local source = table.concat({
			"return {",
			"\tcontrols = {",
			"\t\tcount = {",
			'\t\t\ttype = "Number",',
			"\t\t\tdefault = 5,",
			"\t\t\trange = NumberRange.new(0, 100),",
			"\t\t},",
			"\t},",
			"\tstories = {",
			"\t\t{",
			'\t\t\tname = "Override",',
			"\t\t\tcontrols = {",
			"\t\t\t\tcount = {",
			'\t\t\t\t\ttype = "Number",',
			"\t\t\t\t\tdefault = -10,",
			"\t\t\t\t\trange = NumberRange.new(0, 100),",
			"\t\t\t\t},",
			"\t\t\t},",
			"\t\t\tstory = function() end,",
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
			"Group.story"
		)

		expect(result).toEqual({
			lines = {},
			firstLine = nil,
		})
	end)

	test("highlights an entry-only control when group defaults define a different control", function()
		local source = table.concat({
			"return {",
			"\tcontrols = {",
			'\t\ttheme = "Dark",',
			"\t},",
			"\tstories = {",
			"\t\t{",
			'\t\t\tname = "EntryOnly",',
			"\t\t\tcontrols = {",
			"\t\t\t\tcount = {",
			'\t\t\t\t\ttype = "Number",',
			"\t\t\t\t\tdefault = -10,",
			"\t\t\t\t\trange = NumberRange.new(0, 100),",
			"\t\t\t\t},",
			"\t\t\t},",
			"\t\t\tstory = function() end,",
			"\t\t},",
			"\t},",
			"}",
		}, "\n")

		local result = locateErrorInSource(
			source,
			'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
			"Group.story"
		)

		expect(result.firstLine).toBe(11)
		expect(result.lines[11]).toBe(true)
	end)

	test("returns no highlighted lines for empty inputs or unrecognized errors", function()
		expect(locateErrorInSource("", "something broke")).toEqual({
			lines = {},
			firstLine = nil,
		})

		expect(locateErrorInSource("return {}", "unrelated error without location")).toEqual({
			lines = {},
			firstLine = nil,
		})
	end)
end)

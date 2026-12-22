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
			'PluginDebugService.user_Flipbook.rbxm.Flipbook.Packages._Index.flipbook-labs_storyteller@1.16.0.storyteller.dist.controls.migrateControlsSchema:58: Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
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
end)

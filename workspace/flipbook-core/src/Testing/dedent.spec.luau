local JestGlobals = require("@pkg/JestGlobals")

local dedent = require("./dedent")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("strips common tab indentation and trailing whitespace-only lines", function()
	local source = dedent([[
		return {
			name = "Example",
			storyRoots = { script.Parent },
		}
	]])

	expect(source).toBe('return {\n\tname = "Example",\n\tstoryRoots = { script.Parent },\n}')
end)

test("strips common space indentation while preserving internal blank lines", function()
	local source = dedent("\n    local a = 1\n\n      local b = 2\n  ")

	expect(source).toBe("local a = 1\n\n  local b = 2")
end)

test("leaves unindented and empty strings intact", function()
	expect(dedent("return true")).toBe("return true")
	expect(dedent("")).toBe("")
	expect(dedent("   \t  ")).toBe("")
end)

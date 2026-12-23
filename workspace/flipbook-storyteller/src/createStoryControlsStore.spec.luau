local JestGlobals = require("@pkg/JestGlobals")
local Storyteller = require("@pkg/Storyteller")

local createStoryControlsStore = require("./createStoryControlsStore")

local describe = JestGlobals.describe
local expect = JestGlobals.expect
local test = JestGlobals.test

local SCHEMA: Storyteller.StoryControlsSchema = {
	name = Storyteller.createStringControl("Alice"),
	count = Storyteller.createNumberControl(5),
}

describe("getControlValue", function()
	test("returns the schema default before any override is set", function()
		local store = createStoryControlsStore(SCHEMA)

		expect(store.getControlValue("name")()).toBe("Alice")
		expect(store.getControlValue("count")()).toBe(5)
	end)

	test("returns the override after setControl is called", function()
		local store = createStoryControlsStore(SCHEMA)

		store.setControl("name", "Bob")

		expect(store.getControlValue("name")()).toBe("Bob")
	end)

	test("override does not affect other controls", function()
		local store = createStoryControlsStore(SCHEMA)

		store.setControl("name", "Bob")

		expect(store.getControlValue("count")()).toBe(5)
	end)

	test("returns the same getter reference on repeated calls for the same key", function()
		local store = createStoryControlsStore(SCHEMA)

		local getter1 = store.getControlValue("name")
		local getter2 = store.getControlValue("name")

		expect(getter1).toBe(getter2)
	end)
end)

describe("getControls", function()
	test("returns a flat map of all effective control values", function()
		local store = createStoryControlsStore(SCHEMA)

		expect(store.getControls()).toEqual({
			name = "Alice",
			count = 5,
		})
	end)

	test("reflects overrides in the full map", function()
		local store = createStoryControlsStore(SCHEMA)

		store.setControl("name", "Charlie")

		expect(store.getControls()).toEqual({
			name = "Charlie",
			count = 5,
		})
	end)

	test("returns an empty table when created with no schema", function()
		local store = createStoryControlsStore()

		expect(store.getControls()).toEqual({})
	end)
end)

describe("resetControls", function()
	test("restores overridden controls back to their schema defaults", function()
		local store = createStoryControlsStore(SCHEMA)
		store.setControl("name", "Bob")
		store.setControl("count", 10)

		store.resetControls()

		expect(store.getControlValue("name")()).toBe("Alice")
		expect(store.getControlValue("count")()).toBe(5)
		expect(store.getControls()).toEqual({
			name = "Alice",
			count = 5,
		})
	end)
end)

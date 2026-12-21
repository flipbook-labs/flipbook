local JestGlobals = require("@pkg/JestGlobals")

local createLoadedStorybook = require("./createLoadedStorybook")
local watchStoryRoots = require("./watchStoryRoots")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local outer: Folder
local inner: Folder
local module: ModuleScript
local changeCount: number
local stopWatching: () -> ()

beforeEach(function()
	outer = Instance.new("Folder")
	inner = Instance.new("Folder")
	inner.Parent = outer
	module = Instance.new("ModuleScript")
	module.Name = "Helper"
	module.Parent = inner

	local storybook = createLoadedStorybook()
	storybook.storyRoots = { outer, inner }

	changeCount = 0
	stopWatching = watchStoryRoots(storybook, function()
		changeCount += 1
	end)
end)

afterEach(function()
	stopWatching()
	module:Destroy()
	outer:Destroy()
end)

test("changes made together lead to one call", function()
	for _ = 1, 3 do
		local added = Instance.new("ModuleScript")
		added.Parent = inner
	end
	task.wait()

	expect(changeCount).toBe(1)
end)

test("a module that leaves one root is still watched while another root contains it", function()
	local sibling = Instance.new("Folder")
	sibling.Parent = outer
	module.Parent = sibling
	task.wait()
	changeCount = 0

	module.Name = "Helper.story"
	task.wait()

	expect(changeCount).toBe(1)
end)

test("a module that leaves every root is no longer watched", function()
	module.Parent = nil
	task.wait()
	changeCount = 0

	module.Name = "Helper.story"
	task.wait()

	expect(changeCount).toBe(0)
end)

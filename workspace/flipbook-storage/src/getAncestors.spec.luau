local JestGlobals = require("@pkg/JestGlobals")

local getAncestors = require("./getAncestors")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("returns ancestors ordered from nearest parent to root", function()
	local root = Instance.new("Folder")
	local child = Instance.new("Folder")
	child.Parent = root
	local leaf = Instance.new("ModuleScript")
	leaf.Parent = child

	expect(getAncestors(leaf)).toEqual({ child, root })

	root:Destroy()
end)

test("returns an empty list for an unparented instance", function()
	local root = Instance.new("Folder")

	expect(getAncestors(root)).toEqual({})

	root:Destroy()
end)

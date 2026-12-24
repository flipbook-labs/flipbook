local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")

local getInstancePath = require("./getInstancePath")

local afterEach = JestGlobals.afterEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local folder: Folder?

local function createFolder(children: { [string]: Instance }): Folder
	local root = Instance.new("Folder")
	root.Name = "Root"

	for name, child in children do
		child.Name = name
		child.Parent = root
	end

	return root
end

afterEach(function()
	if folder then
		folder:Destroy()
		folder = nil
	end
end)

test("services are treated as the root", function()
	expect(getInstancePath(ReplicatedStorage)).toBe("ReplicatedStorage")
end)

test("works on nested instances", function()
	local module = Instance.new("ModuleScript")

	local root = createFolder({
		foo = createFolder({
			bar = module,
		}),
	})
	root.Parent = ReplicatedStorage
	folder = root

	expect(getInstancePath(module)).toBe("ReplicatedStorage/Root/foo/bar")
end)

test("works with spec files", function()
	local module = Instance.new("ModuleScript")

	local root = createFolder({
		foo = createFolder({
			["bar.spec"] = module,
		}),
	})
	root.Parent = ReplicatedStorage
	folder = root

	expect(getInstancePath(module)).toBe("ReplicatedStorage/Root/foo/bar.spec")
end)

test("path separator can be changed", function()
	local module = Instance.new("ModuleScript")

	local root = createFolder({
		foo = createFolder({
			bar = module,
		}),
	})
	root.Parent = ReplicatedStorage
	folder = root

	expect(getInstancePath(module, " > ")).toBe("ReplicatedStorage > Root > foo > bar")
end)

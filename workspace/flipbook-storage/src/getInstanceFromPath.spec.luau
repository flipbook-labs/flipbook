local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")

local getInstanceFromPath = require("./getInstanceFromPath")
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

test("gets services", function()
	local service = getInstanceFromPath("ReplicatedStorage")
	expect(service).toBe(ReplicatedStorage)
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

	expect(getInstanceFromPath(getInstancePath(module))).toBe(module)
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

	local resolved = getInstanceFromPath(getInstancePath(module))
	expect(resolved).toBe(module)
end)

test("finds spec files BEFORE the module it is associated with", function()
	local module = Instance.new("ModuleScript")

	local root = createFolder({
		foo = createFolder({
			bar = Instance.new("ModuleScript"),
			["bar.spec"] = module,
		}),
	})
	root.Parent = ReplicatedStorage
	folder = root

	expect(getInstanceFromPath(getInstancePath(module))).toBe(module)
end)

test("returns nil if the first part of the path is not a service", function()
	expect(getInstanceFromPath("Part")).toBeUndefined()
end)

test("returns nil if the path does not exist", function()
	expect(getInstanceFromPath("Foo.story")).toBeUndefined()
	expect(getInstanceFromPath("Path/To/Foo.story")).toBeUndefined()
	expect(getInstanceFromPath("ReplicatedStorage/Foo/Bar/Baz")).toBeUndefined()
	expect(getInstanceFromPath("ReplicatedStorage/Sample.story")).toBeUndefined()
	expect(getInstanceFromPath("ReplicatedStorage/Sample.spec")).toBeUndefined()
end)

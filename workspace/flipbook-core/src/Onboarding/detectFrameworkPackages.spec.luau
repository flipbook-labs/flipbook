local JestGlobals = require("@pkg/JestGlobals")

local UiFramework = require("./UiFramework")
local detectFrameworkPackages = require("./detectFrameworkPackages")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local root: Instance

beforeEach(function()
	root = Instance.new("Folder")
	root.Name = "FakeReplicatedStorage"
end)

afterEach(function()
	root:Destroy()
end)

test("returns an empty map for Plain Luau", function()
	local detected = detectFrameworkPackages(UiFramework.Plain, { root })
	expect(next(detected) == nil).toBe(true)
end)

test("detects React and ReactRoblox in Packages while ignoring _Index internals", function()
	local packages = Instance.new("Folder")
	packages.Name = "Packages"
	packages.Parent = root

	local indexFolder = Instance.new("Folder")
	indexFolder.Name = "_Index"
	indexFolder.Parent = packages

	local internalReact = Instance.new("ModuleScript")
	internalReact.Name = "React"
	internalReact.Parent = indexFolder

	local topReact = Instance.new("ModuleScript")
	topReact.Name = "React"
	topReact.Parent = packages

	local topReactRoblox = Instance.new("ModuleScript")
	topReactRoblox.Name = "ReactRoblox"
	topReactRoblox.Parent = packages

	local detected = detectFrameworkPackages(UiFramework.React, { root })
	expect(detected.React).toBe(topReact)
	expect(detected.ReactRoblox).toBe(topReactRoblox)
	expect(detected.React).never.toBe(internalReact)
end)

test("matches alias casing and returns nil for missing packages", function()
	local packages = Instance.new("Folder")
	packages.Name = "Packages"
	packages.Parent = root

	local fusion = Instance.new("ModuleScript")
	fusion.Name = "fusion"
	fusion.Parent = packages

	local vide = Instance.new("ModuleScript")
	vide.Name = "Vide"
	vide.Parent = packages

	local roact = Instance.new("ModuleScript")
	roact.Name = "Roact"
	roact.Parent = packages

	local iris = Instance.new("ModuleScript")
	iris.Name = "Iris"
	iris.Parent = packages

	expect(detectFrameworkPackages(UiFramework.Fusion, { root }).Fusion).toBe(fusion)
	expect(detectFrameworkPackages(UiFramework.Vide, { root }).Vide).toBe(vide)
	expect(detectFrameworkPackages(UiFramework.Roact, { root }).Roact).toBe(roact)
	expect(detectFrameworkPackages(UiFramework.Iris, { root }).Iris).toBe(iris)
	expect(detectFrameworkPackages(UiFramework.React, { root }).React).toBeNil()
end)

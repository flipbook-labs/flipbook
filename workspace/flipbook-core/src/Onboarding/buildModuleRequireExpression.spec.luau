local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")

local buildModuleRequireExpression = require("./buildModuleRequireExpression")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local root: Folder

beforeEach(function()
	root = Instance.new("Folder")
	root.Name = "OnboardingRequireExprTest"
	root.Parent = ReplicatedStorage
end)

afterEach(function()
	root:Destroy()
end)

test("uses GetService and dot access for identifier-safe module paths", function()
	local packages = Instance.new("Folder")
	packages.Name = "Packages"
	packages.Parent = root

	local react = Instance.new("ModuleScript")
	react.Name = "React"
	react.Parent = packages

	expect(buildModuleRequireExpression(react)).toBe(
		'game:GetService("ReplicatedStorage").OnboardingRequireExprTest.Packages.React'
	)
end)

test("escapes non-identifier names and Luau keywords with bracket access", function()
	local dashed = Instance.new("Folder")
	dashed.Name = "my-packages"
	dashed.Parent = root

	local keywordFolder = Instance.new("Folder")
	keywordFolder.Name = "function"
	keywordFolder.Parent = dashed

	local spacedModule = Instance.new("ModuleScript")
	spacedModule.Name = "React Roblox"
	spacedModule.Parent = keywordFolder

	expect(buildModuleRequireExpression(spacedModule)).toBe(
		'game:GetService("ReplicatedStorage").OnboardingRequireExprTest["my-packages"]["function"]["React Roblox"]'
	)
end)

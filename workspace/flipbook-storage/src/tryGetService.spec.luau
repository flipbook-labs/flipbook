local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")

local tryGetService = require("./tryGetService")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("returns an existing DataModel service", function()
	expect(tryGetService("ReplicatedStorage")).toBe(ReplicatedStorage)
end)

test("returns nil when no service matches the name", function()
	expect(tryGetService("NonExistentServiceForFlipbookSpec")).toBeUndefined()
end)

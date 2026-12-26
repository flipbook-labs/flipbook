local JestGlobals = require("@pkg/JestGlobals")

local getActiveDiscoveryPaths = require("./getActiveDiscoveryPaths")

local expect = JestGlobals.expect
local test = JestGlobals.test

local DEFAULT_PATHS = {
	"ReplicatedStorage",
	"StarterGui",
	"Workspace",
}

test("returns all default paths when nothing is disabled or added", function()
	local active = getActiveDiscoveryPaths(DEFAULT_PATHS, {
		disabledDefaults = {},
		customPaths = {},
	})

	expect(active).toEqual(DEFAULT_PATHS)
end)

test("omits disabled default paths and disabled custom paths", function()
	local active = getActiveDiscoveryPaths(DEFAULT_PATHS, {
		disabledDefaults = { "StarterGui" },
		customPaths = {
			{ path = "PluginDebugService", enabled = true },
			{ path = "Lighting", enabled = false },
		},
	})

	expect(active).toEqual({
		"ReplicatedStorage",
		"Workspace",
		"PluginDebugService",
	})
end)

test("deduplicates custom paths that overlap an enabled default path", function()
	local active = getActiveDiscoveryPaths(DEFAULT_PATHS, {
		disabledDefaults = {},
		customPaths = {
			{ path = "Workspace", enabled = true },
			{ path = "ReplicatedStorage/UI", enabled = true },
			{ path = "ReplicatedStorage/UI", enabled = true },
		},
	})

	expect(active).toEqual({
		"ReplicatedStorage",
		"StarterGui",
		"Workspace",
		"ReplicatedStorage/UI",
	})
end)

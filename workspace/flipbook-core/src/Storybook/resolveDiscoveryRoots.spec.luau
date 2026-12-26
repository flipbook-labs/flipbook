local JestGlobals = require("@pkg/JestGlobals")

local resolveDiscoveryRoots = require("./resolveDiscoveryRoots")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("resolves configured paths, trims whitespace and slashes, skips missing paths, and deduplicates", function()
	local folderA = Instance.new("Folder")
	local folderB = Instance.new("Folder")
	local byPath: { [string]: Instance } = {
		["ReplicatedStorage"] = folderA,
		["ReplicatedStorage/UI"] = folderB,
	}

	local roots = resolveDiscoveryRoots({
		" ReplicatedStorage ",
		"/ReplicatedStorage/UI/",
		"DoesNotExist",
		"",
		"ReplicatedStorage",
	}, {
		resolvePath = function(path)
			return byPath[path]
		end,
	})

	expect(roots).toEqual({ folderA, folderB })

	folderA:Destroy()
	folderB:Destroy()
end)

test("includes the runtime root only when includeRuntimeRoot is enabled", function()
	local folderA = Instance.new("Folder")
	local runtimeRoot: Instance = Instance.new("Folder")

	local withoutRuntime = resolveDiscoveryRoots({ "ReplicatedStorage" }, {
		includeRuntimeRoot = false,
		runtimeRoot = runtimeRoot,
		resolvePath = function(path)
			return if path == "ReplicatedStorage" then folderA else nil
		end,
	})
	expect(withoutRuntime).toEqual({ folderA })

	local withRuntime = resolveDiscoveryRoots({ "ReplicatedStorage" }, {
		includeRuntimeRoot = true,
		runtimeRoot = runtimeRoot,
		resolvePath = function(path)
			return if path == "ReplicatedStorage" then folderA else nil
		end,
	})
	expect(withRuntime).toEqual({ folderA :: Instance, runtimeRoot })

	folderA:Destroy()
	runtimeRoot:Destroy()
end)

test("does not duplicate the runtime root when a configured path resolves to it", function()
	local runtimeRoot: Instance = Instance.new("Folder")

	local roots = resolveDiscoveryRoots({ "Flipbook" }, {
		includeRuntimeRoot = true,
		runtimeRoot = runtimeRoot,
		resolvePath = function()
			return runtimeRoot
		end,
	})

	expect(roots).toEqual({ runtimeRoot })

	runtimeRoot:Destroy()
end)

local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local useModuleSource = require("./useModuleSource")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local container: Folder
local root: ReactRoblox.RootType

beforeEach(function()
	container = Instance.new("Folder")
	container.Parent = CoreGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

test("reads a module's Source and updates when Source changes", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Source = "return {}"
	storyModule.Parent = container

	local latestSource: string? = nil

	local function Probe(props: { module: ModuleScript? })
		latestSource = useModuleSource(props.module)
		return nil
	end

	act(function()
		root:render(React.createElement(Probe, { module = storyModule }))
	end)

	expect(latestSource).toBe("return {}")

	act(function()
		storyModule.Source = "return { name = 'Updated' }"
	end)

	expect(latestSource).toBe("return { name = 'Updated' }")
end)

test("returns nil for missing or empty module Source", function()
	local emptyModule = Instance.new("ModuleScript")
	emptyModule.Source = ""
	emptyModule.Parent = container

	local latestSource: string? = "initial"

	local function Probe(props: { module: ModuleScript? })
		latestSource = useModuleSource(props.module)
		return nil
	end

	act(function()
		root:render(React.createElement(Probe, { module = nil }))
	end)
	expect(latestSource).toBeNil()

	act(function()
		root:render(React.createElement(Probe, { module = emptyModule }))
	end)
	expect(latestSource).toBeNil()
end)

local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local act = ReactRoblox.act
local e = React.createElement

-- Storyteller finds and loads Storybook modules asynchronously, so the tests
-- poll for each expected change instead of waiting a fixed time.
local POLL_INTERVAL_SECONDS = 0.1
local POLL_TIMEOUT_SECONDS = 3

type StorybookEntry = {
	source: Instance?,
	storybook: { source: Instance? }?,
}

-- Required in beforeEach, after React.useRef is spied on.
local StorybookTreeView: typeof(require("./StorybookTreeView"))

local container: Folder
local fixtureRoot: Folder
local root: ReactRoblox.RootType
local useRefSpy: typeof(jest.spyOn(React, "useRef"))

beforeEach(function()
	-- The lookup tables are private to the component, so the tests reach them
	-- through the refs that React.useRef returns.
	useRefSpy = jest.spyOn(React, "useRef")
	StorybookTreeView = require("./StorybookTreeView")

	container = Instance.new("Folder")
	container.Parent = CoreGui
	fixtureRoot = Instance.new("Folder")
	fixtureRoot.Name = "StorybookTreeViewSpec"
	fixtureRoot.Parent = ReplicatedStorage
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	fixtureRoot:Destroy()
	container:Destroy()
end)

local function createStorybookModule(name: string, source: string): ModuleScript
	local storybookModule = Instance.new("ModuleScript")
	storybookModule.Name = `{name}.storybook`
	storybookModule.Source = source
	storybookModule.Parent = fixtureRoot
	return storybookModule
end

local function countEntries(storybookModule: ModuleScript): number
	-- A ref is the same table on every render, so count each one once.
	local tables: { [{ [unknown]: unknown }]: boolean } = {}
	for _, result in useRefSpy.mock.results do
		local current = result.value.current
		if typeof(current) == "table" then
			tables[current] = true
		end
	end

	local count = 0
	for entries in tables do
		for _, value in entries do
			if typeof(value) == "table" then
				local entry = (value :: unknown) :: StorybookEntry
				local storybook = entry.storybook
				if entry.source == storybookModule or (storybook and storybook.source == storybookModule) then
					count += 1
				end
			end
		end
	end
	return count
end

local function waitForEntries(storybookModule: ModuleScript, expected: number)
	local elapsed = 0
	while countEntries(storybookModule) ~= expected and elapsed < POLL_TIMEOUT_SECONDS do
		act(function()
			task.wait(POLL_INTERVAL_SECONDS)
		end)
		elapsed += POLL_INTERVAL_SECONDS
	end
	expect(countEntries(storybookModule)).toBe(expected)
end

local function renderTree()
	act(function()
		root:render(e(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			StorybookTreeView = e(StorybookTreeView),
		}))
	end)
end

test("forgets available and unavailable storybooks when their rows are removed", function()
	local available = createStorybookModule("Available", "return { storyRoots = { script.Parent } }")
	local unavailable = createStorybookModule("Unavailable", "return {")
	renderTree()
	waitForEntries(available, 1)
	waitForEntries(unavailable, 1)

	available:Destroy()
	waitForEntries(available, 0)
	expect(countEntries(unavailable)).toBe(1)

	unavailable:Destroy()
	waitForEntries(unavailable, 0)
end)

test("forgets the remaining storybooks when it unmounts", function()
	local available = createStorybookModule("Available", "return { storyRoots = { script.Parent } }")
	local unavailable = createStorybookModule("Unavailable", "return {")
	renderTree()
	waitForEntries(available, 1)
	waitForEntries(unavailable, 1)

	act(function()
		root:unmount()
	end)

	expect(countEntries(available)).toBe(0)
	expect(countEntries(unavailable)).toBe(0)
end)

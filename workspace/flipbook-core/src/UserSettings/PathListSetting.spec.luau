local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local createFoundationStub = require("@root/Testing/createFoundationStub")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

local PathListSetting: typeof(require("./PathListSetting"))

local foundation = createFoundationStub()
local root: ReactRoblox.RootType
local latestInstancePickerOnChanged: ((instance: Instance?) -> ())? = nil

local DEFAULT_PATHS = {
	"ReplicatedStorage",
	"Workspace",
}

beforeEach(function()
	latestInstancePickerOnChanged = nil

	jest.mock(script.Parent.Parent.Parent.Parent.RobloxPackages.Foundation, function()
		return foundation.components
	end)

	jest.mock(script.Parent.Parent.Common.InstancePicker, function()
		return function(props: { onChanged: (instance: Instance?) -> () })
			latestInstancePickerOnChanged = props.onChanged
			return nil
		end
	end)

	PathListSetting = require("./PathListSetting")
	root = ReactRoblox.createRoot(Instance.new("Folder"))
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
end)

local function findButtonByTestId(testId: string): { [string]: unknown }?
	for _, props in foundation.getMountedProps("Button") do
		if props.testId == testId then
			return props
		end
	end
	return nil
end

local function findIconButtonByTestId(testId: string): { [string]: unknown }?
	for _, props in foundation.getMountedProps("IconButton") do
		if props.testId == testId then
			return props
		end
	end
	return nil
end

local function getTextInput()
	return foundation.getMountedProps("TextInput")[1]
end

test("adds normalized paths from text input and prevents duplicates", function()
	local currentPaths = { "ReplicatedStorage" }
	local onChanged = jest.fn(function(nextPaths: { string })
		currentPaths = nextPaths
	end)

	local function renderSetting()
		act(function()
			root:render(React.createElement(PathListSetting, {
				label = "Discovery paths",
				paths = currentPaths,
				defaultPaths = DEFAULT_PATHS,
				isDefault = false,
				onChanged = onChanged,
			}))
		end)
	end

	renderSetting()

	local addButton = findButtonByTestId("add-discovery-path")
	assert(addButton, "expected Add button")
	expect(addButton.isDisabled).toBe(true)

	-- Typing a duplicate path keeps Add disabled.
	act(function()
		getTextInput().onChanged(" /ReplicatedStorage/ ")
	end)
	addButton = findButtonByTestId("add-discovery-path")
	assert(addButton, "expected Add button")
	expect(addButton.isDisabled).toBe(true)

	-- Typing a new path enables Add and appends the normalized value.
	act(function()
		getTextInput().onChanged(" /PluginDebugService/ ")
	end)
	addButton = findButtonByTestId("add-discovery-path")
	assert(addButton, "expected Add button")
	expect(addButton.isDisabled).toBe(false)

	act(function()
		(addButton.onActivated :: () -> ())()
	end)

	expect(currentPaths).toEqual({ "ReplicatedStorage", "PluginDebugService" })
	expect(getTextInput().text).toBe("")
end)

test("removes individual paths and resets to defaults", function()
	local currentPaths = { "ReplicatedStorage", "PluginDebugService" }
	local onChanged = jest.fn(function(nextPaths: { string })
		currentPaths = nextPaths
	end)

	act(function()
		root:render(React.createElement(PathListSetting, {
			label = "Discovery paths",
			paths = currentPaths,
			defaultPaths = DEFAULT_PATHS,
			isDefault = false,
			onChanged = onChanged,
		}))
	end)

	local removeButton = findIconButtonByTestId("remove-path-PluginDebugService")
	assert(removeButton, "expected remove button for PluginDebugService")
	act(function()
		(removeButton.onActivated :: () -> ())()
	end)
	expect(currentPaths).toEqual({ "ReplicatedStorage" })

	local resetButton = findButtonByTestId("reset-discovery-paths")
	assert(resetButton, "expected Reset to defaults button")
	act(function()
		(resetButton.onActivated :: () -> ())()
	end)
	expect(currentPaths).toEqual(DEFAULT_PATHS)
end)

test("hides the reset button when paths already match defaults", function()
	act(function()
		root:render(React.createElement(PathListSetting, {
			label = "Discovery paths",
			paths = DEFAULT_PATHS,
			defaultPaths = DEFAULT_PATHS,
			isDefault = true,
			onChanged = function() end,
		}))
	end)

	expect(findButtonByTestId("reset-discovery-paths")).toBeNil()
end)

test("adds the DataModel path of an instance picked from Explorer", function()
	local folder = Instance.new("Folder")
	folder.Name = "PickedStoriesFolder"
	folder.Parent = ReplicatedStorage

	local currentPaths = { "Workspace" }

	act(function()
		root:render(React.createElement(PathListSetting, {
			label = "Discovery paths",
			paths = currentPaths,
			defaultPaths = DEFAULT_PATHS,
			isDefault = false,
			onChanged = function(nextPaths)
				currentPaths = nextPaths
			end,
		}))
	end)

	assert(latestInstancePickerOnChanged, "expected InstancePicker to mount")
	local onPicked = latestInstancePickerOnChanged
	act(function()
		onPicked(folder)
	end)

	expect(currentPaths).toEqual({ "Workspace", "ReplicatedStorage/PickedStoriesFolder" })

	folder:Destroy()
end)

test("marks paths that do not resolve in the DataModel as not found", function()
	local existingFolder = Instance.new("Folder")

	act(function()
		root:render(React.createElement(PathListSetting, {
			label = "Discovery paths",
			paths = { "ReplicatedStorage", "MissingFolder" },
			defaultPaths = DEFAULT_PATHS,
			isDefault = false,
			onChanged = function() end,
			resolvePath = function(path)
				return if path == "ReplicatedStorage" then existingFolder else nil
			end,
		}))
	end)

	local notFoundCount = 0
	for _, props in foundation.getMountedProps("Text") do
		if props.Text == "Not found" then
			notFoundCount += 1
		end
	end

	expect(notFoundCount).toBe(1)

	existingFolder:Destroy()
end)

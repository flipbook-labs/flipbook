local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local createFoundationStub = require("@root/Testing/createFoundationStub")
local defaultSettings = require("@root/UserSettings/defaultSettings")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

type PathListValue = defaultSettings.PathListValue

local PathListSetting: typeof(require("./PathListSetting"))

local foundation = createFoundationStub()
local root: ReactRoblox.RootType
local latestInstancePickerOnChanged: ((instance: Instance?) -> ())? = nil

local DEFAULT_PATHS = {
	"ReplicatedStorage",
	"Workspace",
}

local EMPTY_VALUE: PathListValue = {
	disabledDefaults = {},
	customPaths = {},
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

local function countFadedRows(): number
	local count = 0
	for _, props in foundation.getMountedProps("View") do
		if props.GroupTransparency ~= nil then
			count += 1
		end
	end
	return count
end

test("toggles default paths hidden and visible with the eye icon and fades hidden rows", function()
	local currentValue = EMPTY_VALUE

	local function renderSetting()
		act(function()
			root:render(React.createElement(PathListSetting, {
				label = "Discovery paths",
				value = currentValue,
				defaultPaths = DEFAULT_PATHS,
				isDefault = #currentValue.disabledDefaults == 0 and #currentValue.customPaths == 0,
				onChanged = function(nextValue)
					currentValue = nextValue
				end,
			}))
		end)
	end

	renderSetting()

	-- Default paths have a toggle button and no remove button.
	local toggleWorkspace = findIconButtonByTestId("toggle-default-path-Workspace")
	assert(toggleWorkspace, "expected toggle button for Workspace")
	expect(toggleWorkspace.icon).toBe("Eye")
	expect(findIconButtonByTestId("remove-custom-path-Workspace")).toBeNil()
	expect(countFadedRows()).toBe(0)
	expect(findButtonByTestId("reset-discovery-paths")).toBeNil()

	act(function()
		(toggleWorkspace.onActivated :: () -> ())()
	end)
	expect(currentValue).toEqual({
		disabledDefaults = { "Workspace" },
		customPaths = {},
	})

	renderSetting()
	toggleWorkspace = findIconButtonByTestId("toggle-default-path-Workspace")
	assert(toggleWorkspace, "expected toggle button for Workspace after hiding")
	expect(toggleWorkspace.icon).toBe("EyeSlash")
	expect(countFadedRows()).toBe(1)
	expect(findButtonByTestId("reset-discovery-paths")).toBeDefined()

	act(function()
		(toggleWorkspace.onActivated :: () -> ())()
	end)
	expect(currentValue).toEqual(EMPTY_VALUE)
end)

test("adds normalized custom paths, toggles them hidden, removes them, and resets to defaults", function()
	local currentValue = EMPTY_VALUE

	local function renderSetting()
		act(function()
			root:render(React.createElement(PathListSetting, {
				label = "Discovery paths",
				value = currentValue,
				defaultPaths = DEFAULT_PATHS,
				isDefault = #currentValue.disabledDefaults == 0 and #currentValue.customPaths == 0,
				onChanged = function(nextValue)
					currentValue = nextValue
				end,
			}))
		end)
	end

	renderSetting()

	local addButton = findButtonByTestId("add-discovery-path")
	assert(addButton, "expected Add button")
	expect(addButton.isDisabled).toBe(true)

	-- Typing an already-enabled default path keeps Add disabled.
	act(function()
		getTextInput().onChanged(" /ReplicatedStorage/ ")
	end)
	addButton = findButtonByTestId("add-discovery-path")
	assert(addButton, "expected Add button")
	expect(addButton.isDisabled).toBe(true)

	-- Typing a custom path enables Add and appends it as enabled.
	act(function()
		getTextInput().onChanged(" /PluginDebugService/ ")
	end)
	addButton = findButtonByTestId("add-discovery-path")
	assert(addButton, "expected Add button")
	expect(addButton.isDisabled).toBe(false)

	act(function()
		(addButton.onActivated :: () -> ())()
	end)

	expect(currentValue).toEqual({
		disabledDefaults = {},
		customPaths = {
			{ path = "PluginDebugService", enabled = true },
		},
	})
	expect(getTextInput().text).toBe("")

	renderSetting()

	-- Hide the custom path temporarily with the eye icon.
	local toggleCustom = findIconButtonByTestId("toggle-custom-path-PluginDebugService")
	assert(toggleCustom, "expected toggle button for custom path")
	expect(toggleCustom.icon).toBe("Eye")

	act(function()
		(toggleCustom.onActivated :: () -> ())()
	end)
	expect(currentValue).toEqual({
		disabledDefaults = {},
		customPaths = {
			{ path = "PluginDebugService", enabled = false },
		},
	})

	renderSetting()
	expect(countFadedRows()).toBe(1)
	toggleCustom = findIconButtonByTestId("toggle-custom-path-PluginDebugService")
	assert(toggleCustom, "expected toggle button for hidden custom path")
	expect(toggleCustom.icon).toBe("EyeSlash")

	-- Permanently remove the custom path with X.
	local removeCustom = findIconButtonByTestId("remove-custom-path-PluginDebugService")
	assert(removeCustom, "expected remove button for custom path")
	act(function()
		(removeCustom.onActivated :: () -> ())()
	end)
	expect(currentValue).toEqual(EMPTY_VALUE)

	-- Reset restores both disabled defaults and removes custom overrides.
	currentValue = {
		disabledDefaults = { "Workspace" },
		customPaths = {
			{ path = "Lighting", enabled = true },
		},
	}
	renderSetting()

	local resetButton = findButtonByTestId("reset-discovery-paths")
	assert(resetButton, "expected Reset to defaults button")
	act(function()
		(resetButton.onActivated :: () -> ())()
	end)
	expect(currentValue).toEqual(EMPTY_VALUE)
end)

test("re-enables a hidden default path when typed or picked again", function()
	local currentValue: PathListValue = {
		disabledDefaults = { "Workspace" },
		customPaths = {},
	}

	act(function()
		root:render(React.createElement(PathListSetting, {
			label = "Discovery paths",
			value = currentValue,
			defaultPaths = DEFAULT_PATHS,
			isDefault = false,
			onChanged = function(nextValue)
				currentValue = nextValue
			end,
		}))
	end)

	act(function()
		getTextInput().onChanged("Workspace")
	end)

	local addButton = findButtonByTestId("add-discovery-path")
	assert(addButton, "expected Add button")
	expect(addButton.isDisabled).toBe(false)

	act(function()
		(addButton.onActivated :: () -> ())()
	end)

	expect(currentValue).toEqual(EMPTY_VALUE)
end)

test("adds the DataModel path of an instance picked from Explorer as a custom path", function()
	local folder = Instance.new("Folder")
	folder.Name = "PickedStoriesFolder"
	folder.Parent = ReplicatedStorage

	local currentValue = EMPTY_VALUE

	act(function()
		root:render(React.createElement(PathListSetting, {
			label = "Discovery paths",
			value = currentValue,
			defaultPaths = DEFAULT_PATHS,
			isDefault = true,
			onChanged = function(nextValue)
				currentValue = nextValue
			end,
		}))
	end)

	assert(latestInstancePickerOnChanged, "expected InstancePicker to mount")
	local onPicked = latestInstancePickerOnChanged
	act(function()
		onPicked(folder)
	end)

	expect(currentValue).toEqual({
		disabledDefaults = {},
		customPaths = {
			{ path = "ReplicatedStorage/PickedStoriesFolder", enabled = true },
		},
	})

	folder:Destroy()
end)

test("marks only enabled missing paths as not found", function()
	local existingFolder = Instance.new("Folder")

	act(function()
		root:render(React.createElement(PathListSetting, {
			label = "Discovery paths",
			value = {
				disabledDefaults = {},
				customPaths = {
					{ path = "MissingEnabled", enabled = true },
					{ path = "MissingHidden", enabled = false },
				},
			},
			defaultPaths = DEFAULT_PATHS,
			isDefault = false,
			onChanged = function() end,
			resolvePath = function(path)
				return if path == "ReplicatedStorage" or path == "Workspace" then existingFolder else nil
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

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")
local Sift = require("@pkg/Sift")

local MockPlugin = require("@root/Testing/MockPlugin")
local PluginStore = require("@root/Plugin/PluginStore")
local UserSettingsStore = require("@root/UserSettings/UserSettingsStore")
local defaultSettings = require("@root/UserSettings/defaultSettings")
local useDiscoveryRoots = require("./useDiscoveryRoots")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local container: Folder
local root: ReactRoblox.RootType
local originalPaths: defaultSettings.PathListValue

beforeEach(function()
	container = Instance.new("Folder")
	root = ReactRoblox.createRoot(container)
	PluginStore.get().setPlugin(MockPlugin.new())
	local settingsStore = UserSettingsStore.get()
	settingsStore.waitForLoaded()
	originalPaths = settingsStore.getStorage().discoveryPaths
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	UserSettingsStore.get().setStorage(function(prev)
		return Sift.Dictionary.join(prev, {
			discoveryPaths = originalPaths,
		})
	end)
	container:Destroy()
end)

test("updates resolved roots when settings change or a configured folder is added and removed", function()
	local folderName = "UseDiscoveryRootsSpecFolder"
	local existing = ReplicatedStorage:FindFirstChild(folderName)
	if existing then
		existing:Destroy()
	end

	UserSettingsStore.get().setStorage(function(prev)
		return Sift.Dictionary.join(prev, {
			discoveryPaths = {
				disabledDefaults = defaultSettings.discoveryPaths.defaultPaths,
				customPaths = {
					{ path = `ReplicatedStorage/{folderName}`, enabled = true },
				},
			},
		})
	end)

	local observedRoots: { Instance } = {}
	local function Reader()
		observedRoots = useDiscoveryRoots()
		return nil
	end

	act(function()
		root:render(React.createElement(Reader))
	end)

	expect(table.find(observedRoots, ReplicatedStorage)).toBeNil()

	local targetFolder = Instance.new("Folder")
	targetFolder.Name = folderName
	act(function()
		targetFolder.Parent = ReplicatedStorage
		task.wait()
	end)

	expect(table.find(observedRoots, targetFolder)).toBeDefined()

	act(function()
		targetFolder.Parent = nil
		task.wait()
	end)

	expect(table.find(observedRoots, targetFolder)).toBeNil()

	targetFolder:Destroy()
end)

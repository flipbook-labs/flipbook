local HttpService = game:GetService("HttpService")

local Charm = require("@pkg/Charm")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local JestGlobals = require("@pkg/JestGlobals")
local t = require("@pkg/t")

local createPluginSettingsStore = require("./createPluginSettingsStore")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

type Pluginlike = FlipbookRuntime.Pluginlike

local MOCK_STORAGE_KEY = "MockStorageKey"

local mockPlugin: Pluginlike
local getPlugin: () -> Pluginlike?
local setPlugin: (plugin: Pluginlike?) -> Pluginlike?

local function createStubPlugin(): Pluginlike
	local settings: { [string]: unknown } = {}

	local function simulateDiskAccess()
		task.wait()
		task.wait()
	end

	local stub = {
		GetSetting = function(_self: Pluginlike, key: string): unknown
			simulateDiskAccess()
			return settings[key]
		end,
		SetSetting = function(_self: Pluginlike, key: string, value: unknown)
			simulateDiskAccess()
			settings[key] = value
		end,
		GetMouse = function(): PluginMouse
			-- lute-lint-ignore(no_any)
			return {
				Icon = "rbxassetid://-1",
			} :: any
		end,
		OpenScript = function() end,
	}

	return stub
end

beforeEach(function()
	mockPlugin = createStubPlugin()
	getPlugin, setPlugin = Charm.signal<<Pluginlike?>>(mockPlugin)
end)

afterEach(function()
	-- Give spawned settings reads/writes time to settle before the next test.
	task.wait()
	task.wait()
end)

test("loads until data is read from disk", function()
	mockPlugin:SetSetting(MOCK_STORAGE_KEY, nil)

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			foo = true,
		},
		validate = t.interface({
			foo = t.boolean,
		}),
		getPlugin = getPlugin,
	})

	expect(pluginSettingsStore.getIsLoading()).toBe(true)

	pluginSettingsStore.waitForLoaded()

	expect(pluginSettingsStore.getIsLoading()).toBe(false)
end)

test("waits to load until the plugin signal provides a plugin", function()
	setPlugin(nil)
	mockPlugin:SetSetting(
		MOCK_STORAGE_KEY,
		HttpService:JSONEncode({
			greeting = "Hello!",
		})
	)

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			greeting = "Hi!",
		},
		validate = t.interface({
			greeting = t.string,
		}),
		getPlugin = getPlugin,
	})

	expect(pluginSettingsStore.getIsLoading()).toBe(true)

	setPlugin(mockPlugin)
	pluginSettingsStore.waitForLoaded()

	expect(pluginSettingsStore.getStorage()).toEqual({
		greeting = "Hello!",
	})
end)

test("propagates error signal when failing to read from disk", function()
	mockPlugin:SetSetting(MOCK_STORAGE_KEY, "this is not json")

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			foo = true,
		},
		validate = t.interface({
			foo = t.boolean,
		}),
		getPlugin = getPlugin,
	})

	repeat
		task.wait()
	until pluginSettingsStore.getErr() ~= nil

	expect(pluginSettingsStore.getErr()).toBeDefined()
end)

test("propagates error signal when schema validation fails", function()
	mockPlugin:SetSetting(
		MOCK_STORAGE_KEY,
		HttpService:JSONEncode({
			foo = "this should be a boolean",
		})
	)

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			foo = true,
		},
		validate = t.interface({
			foo = t.boolean,
		}),
		getPlugin = getPlugin,
	})

	repeat
		task.wait()
	until pluginSettingsStore.getErr() ~= nil

	expect(pluginSettingsStore.getErr()).toBeDefined()
end)

test("automatically loads data on disk", function()
	mockPlugin:SetSetting(
		MOCK_STORAGE_KEY,
		HttpService:JSONEncode({
			greeting = "Hello!",
		})
	)

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			greeting = "Hi!",
		},
		validate = t.interface({
			greeting = t.string,
		}),
		getPlugin = getPlugin,
	})

	expect(pluginSettingsStore.getStorage()).toEqual({
		greeting = "Hi!",
	})

	pluginSettingsStore.waitForLoaded()

	expect(pluginSettingsStore.getStorage()).toEqual({
		greeting = "Hello!",
	})
end)

test("fills keys missing from disk with their defaults", function()
	mockPlugin:SetSetting(
		MOCK_STORAGE_KEY,
		HttpService:JSONEncode({
			greeting = "Hello!",
		})
	)

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			greeting = "Hi!",
			farewell = "Bye!",
		},
		validate = t.interface({
			greeting = t.string,
			farewell = t.string,
		}),
		getPlugin = getPlugin,
	})

	pluginSettingsStore.waitForLoaded()

	expect(pluginSettingsStore.getErr()).toBeNil()
	expect(pluginSettingsStore.getStorage()).toEqual({
		greeting = "Hello!",
		farewell = "Bye!",
	})
end)

test("migrates data on disk before validating it", function()
	mockPlugin:SetSetting(
		MOCK_STORAGE_KEY,
		HttpService:JSONEncode({
			salutation = "Hello!",
		})
	)

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			greeting = "Hi!",
		},
		validate = t.interface({
			greeting = t.string,
		}),
		getPlugin = getPlugin,
		migrate = function(saved)
			return {
				greeting = saved.salutation,
			}
		end,
	})

	pluginSettingsStore.waitForLoaded()

	expect(pluginSettingsStore.getErr()).toBeNil()
	expect(pluginSettingsStore.getStorage()).toEqual({
		greeting = "Hello!",
	})
end)

test("setting data writes to disk", function()
	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			farewell = "Bye!",
		},
		validate = t.interface({
			farewell = t.string,
		}),
		getPlugin = getPlugin,
	})

	local newStorage = {
		farewell = "Goodbye!",
	}

	pluginSettingsStore.waitForLoaded()

	expect(mockPlugin:GetSetting(MOCK_STORAGE_KEY)).toBeUndefined()

	pluginSettingsStore.setStorage(newStorage)

	expect(pluginSettingsStore.getStorage()).toEqual(newStorage)
	expect(mockPlugin:GetSetting(MOCK_STORAGE_KEY)).toEqual(HttpService:JSONEncode(newStorage))
end)

test("determines if a setting value is the default", function()
	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			farewell = "Bye!",
		},
		validate = t.interface({
			farewell = t.string,
		}),
		getPlugin = getPlugin,
	})

	expect(pluginSettingsStore.isSettingDefault("farewell")).toBe(true)

	pluginSettingsStore.waitForLoaded()

	pluginSettingsStore.setStorage({
		farewell = "Goodbye!",
	})

	expect(pluginSettingsStore.isSettingDefault("farewell")).toBe(false)
end)

test("compares table settings by value when checking if they match the default", function()
	mockPlugin:SetSetting(
		MOCK_STORAGE_KEY,
		HttpService:JSONEncode({
			paths = { "ReplicatedStorage", "Workspace" },
		})
	)

	local pluginSettingsStore = createPluginSettingsStore({
		storageKey = MOCK_STORAGE_KEY,
		defaultValue = {
			paths = { "ReplicatedStorage", "Workspace" },
		},
		validate = t.interface({
			paths = t.array(t.string),
		}),
		getPlugin = getPlugin,
	})

	pluginSettingsStore.waitForLoaded()

	expect(pluginSettingsStore.isSettingDefault("paths")).toBe(true)

	pluginSettingsStore.setStorage({
		paths = { "ReplicatedStorage" },
	})
	expect(pluginSettingsStore.isSettingDefault("paths")).toBe(false)

	pluginSettingsStore.setStorage({
		paths = { "ReplicatedStorage", "Workspace" },
	})
	expect(pluginSettingsStore.isSettingDefault("paths")).toBe(true)
end)

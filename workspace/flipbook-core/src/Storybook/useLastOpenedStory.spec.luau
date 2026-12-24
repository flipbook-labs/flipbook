local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Charm = require("@pkg/Charm")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local JestGlobals = require("@pkg/JestGlobals")
local ReactRoblox = require("@pkg/ReactRoblox")

local renderHook = require("@root/Testing/renderHook")

type LocalStorage = {
	lastOpenedStoryId: string?,
	lastOpenedStoryPath: string?,
	lastOpenedStorybookPath: string?,
	pinnedInstancePaths: { string }?,
}

local getInstancePath = FlipbookStorage.getInstancePath

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local jest = JestGlobals.jest
local test = JestGlobals.test

type Settings = {
	rememberLastOpenedStory: boolean,
}

local getLocalStorage, setLocalStorage = Charm.signal<<LocalStorage>>({})
local getUserSettings, setUserSettings = Charm.signal<<Settings>>({
	rememberLastOpenedStory = true,
})

local mockLocalStorageStore = {
	getStorage = getLocalStorage,
	setStorage = setLocalStorage,
}

local mockUserSettingsStore = {
	getStorage = getUserSettings,
}

-- Required in beforeEach, after LocalStorageStore and UserSettingsStore are mocked.
local useLastOpenedStory: typeof(require("./useLastOpenedStory"))

local fixtureFolder: Folder

beforeEach(function()
	setLocalStorage({})
	setUserSettings({
		rememberLastOpenedStory = true,
	})

	jest.mock(script.Parent.Parent.Plugin.LocalStorageStore, function()
		return {
			get = function()
				return mockLocalStorageStore
			end,
		}
	end)
	jest.mock(script.Parent.Parent.UserSettings.UserSettingsStore, function()
		return {
			get = function()
				return mockUserSettingsStore
			end,
		}
	end)

	useLastOpenedStory = require("./useLastOpenedStory")

	fixtureFolder = Instance.new("Folder")
	fixtureFolder.Name = `UseLastOpenedStorySpec_{HttpService:GenerateGUID(false)}`
	fixtureFolder.Parent = ReplicatedStorage
end)

afterEach(function()
	fixtureFolder:Destroy()
	jest.resetAllMocks()
end)

local function createModule(name: string): ModuleScript
	local module = Instance.new("ModuleScript")
	module.Name = name
	module.Parent = fixtureFolder
	return module
end

test("saves and restores the module, Storybook, and Story ID", function()
	local storyModule = createModule("Button.story")
	local storybookSource = createModule("Components.storybook")

	local getResult = renderHook(useLastOpenedStory)
	local initial, setLastOpenedStory = getResult()
	expect(initial).toBeUndefined()

	act(function()
		setLastOpenedStory(storyModule, storybookSource, "secondary")
	end)

	expect(getLocalStorage()).toEqual({
		lastOpenedStoryPath = getInstancePath(storyModule),
		lastOpenedStorybookPath = getInstancePath(storybookSource),
		lastOpenedStoryId = "secondary",
	})
	local restored = getResult()
	expect(restored).toEqual({
		storyModule = storyModule,
		storybookSource = storybookSource,
		storyId = "secondary",
	})

	act(function()
		setLastOpenedStory(storyModule, nil, "default")
	end)

	expect(getLocalStorage()).toEqual({
		lastOpenedStoryPath = getInstancePath(storyModule),
		lastOpenedStoryId = "default",
	})
	local restoredOrphan = getResult()
	expect(restoredOrphan).toEqual({
		storyModule = storyModule,
		storyId = "default",
	})

	act(function()
		setLastOpenedStory(nil)
	end)

	expect(getLocalStorage()).toEqual({})
	local cleared = getResult()
	expect(cleared).toBeUndefined()
end)

test("restores older settings that only stored lastOpenedStoryPath", function()
	local storyModule = createModule("Button.story")
	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(storyModule),
	})

	local getResult = renderHook(useLastOpenedStory)
	local lastOpenedStory = getResult()

	expect(lastOpenedStory).toEqual({
		storyModule = storyModule,
	})
end)

test("restores the module when the saved Storybook path no longer exists", function()
	local storyModule = createModule("Button.story")
	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(storyModule),
		lastOpenedStorybookPath = `{getInstancePath(fixtureFolder)}/Missing.storybook`,
		lastOpenedStoryId = "secondary",
	})

	local getResult = renderHook(useLastOpenedStory)
	local lastOpenedStory = getResult()

	expect(lastOpenedStory).toEqual({
		storyModule = storyModule,
		storyId = "secondary",
	})
end)

test("returns nil when rememberLastOpenedStory is off or the saved module is missing", function()
	local storyModule = createModule("Button.story")
	setLocalStorage({
		lastOpenedStoryPath = getInstancePath(storyModule),
		lastOpenedStoryId = "primary",
	})
	setUserSettings({
		rememberLastOpenedStory = false,
	})

	local getResult = renderHook(useLastOpenedStory)
	local disabledResult = getResult()
	expect(disabledResult).toBeUndefined()

	act(function()
		setUserSettings({
			rememberLastOpenedStory = true,
		})
	end)
	local enabledResult = getResult()
	expect(enabledResult).toEqual({
		storyModule = storyModule,
		storyId = "primary",
	})

	act(function()
		setLocalStorage({
			lastOpenedStoryPath = `{getInstancePath(fixtureFolder)}/Removed.story`,
			lastOpenedStoryId = "primary",
		})
	end)
	local missingResult = getResult()
	expect(missingResult).toBeUndefined()
end)

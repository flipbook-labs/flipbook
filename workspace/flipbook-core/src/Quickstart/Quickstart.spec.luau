local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookStorage = require("@workspace/flipbook-storage/src")
local JestGlobals = require("@pkg/JestGlobals")
local Telemetry = require(script.Parent.Parent.Parent["flipbook-telemetry"])
local t = require("@pkg/t")

local MockPlugin = require("@root/Testing/MockPlugin")
local StorySelectionKind = require("@root/Storybook/StorySelectionKind")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createQuickstartStore = require("@root/Quickstart/createQuickstartStore")
local logCallbacks = require("@root/Common/logCallbacks")
local quickstartStories = require("@root/Quickstart/quickstartStories")

local AppMode = FlipbookRuntime.AppMode
local ConsentState = Telemetry.ConsentState
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local sentEvents: { string }

beforeEach(function()
	sentEvents = {}
end)

local function createGrantedTelemetry()
	local savedValue: string? = nil
	local client = Telemetry.create({
		context = {
			buildVersion = "test",
			buildChannel = "dev",
			buildHash = "test",
		},
		storage = {
			read = function()
				return savedValue
			end,
			write = function(value: string)
				savedValue = value
			end,
		},
		transport = function(envelope)
			table.insert(sentEvents, envelope.eventName)
		end,
	})
	client.waitForLoaded()
	client.setConsent(ConsentState.Granted)
	return client
end

test(
	"opening a virtual Quickstart story enables preview actions, disables View Source, and emits no StoryOpened telemetry",
	function()
		local telemetry = createGrantedTelemetry()
		local store = createFlipbookStore({
			mode = AppMode.PluginWidget,
			plugin = MockPlugin.new(),
			telemetry = telemetry,
		})

		expect(store.story.getArePreviewActionsDisabled()).toBe(true)
		expect(store.story.getIsViewSourceDisabled()).toBe(true)

		local firstStory = quickstartStories.getFirst()
		store.openVirtualStory(firstStory)

		expect(store.story.getSelectionKind()).toBe(StorySelectionKind.VirtualStory)
		expect(store.story.getSelectedVirtualStory()).toEqual({
			kind = StorySelectionKind.VirtualStory,
			story = firstStory,
		})
		expect(store.story.getArePreviewActionsDisabled()).toBe(false)
		expect(store.story.getIsViewSourceDisabled()).toBe(true)
		expect(table.find(sentEvents, "StoryOpened")).toBeNil()

		local realModule = Instance.new("ModuleScript")
		realModule.Name = "Real.story"
		store.openStory(realModule, nil)

		expect(store.story.getSelectionKind()).toBe(StorySelectionKind.Story)
		expect(store.story.getArePreviewActionsDisabled()).toBe(false)
		expect(store.story.getIsViewSourceDisabled()).toBe(false)
		expect(table.find(sentEvents, "StoryOpened")).never.toBeNil()

		realModule:Destroy()
	end
)

test("QuickstartStore persists dismiss and show state", function()
	local mockPlugin = MockPlugin.new()
	local storage = FlipbookStorage.createPluginSettingsStore({
		storageKey = "FlipbookLocalStorage",
		defaultValue = {} :: {
			lastOpenedStoryPath: string?,
			pinnedInstancePaths: { string }?,
			isQuickstartDismissed: boolean?,
		},
		validate = t.interface({
			lastOpenedStoryPath = t.optional(t.string),
			pinnedInstancePaths = t.optional(t.array(t.string)),
			isQuickstartDismissed = t.optional(t.boolean),
		}),
		getPlugin = function()
			return mockPlugin
		end,
		log = logCallbacks,
	})

	local quickstartStore = createQuickstartStore(storage)
	quickstartStore.waitForLoaded()

	expect(quickstartStore.getIsDismissed()).toBe(false)

	quickstartStore.dismiss()
	expect(quickstartStore.getIsDismissed()).toBe(true)

	quickstartStore.show()
	expect(quickstartStore.getIsDismissed()).toBe(false)
end)

test("provides self-teaching virtual stories for Controls, Themes, and Journeys", function()
	expect(#quickstartStories.list).toBe(3)
	expect(quickstartStories.getById("quickstart-controls")).toBeDefined()
	expect(quickstartStories.getById("quickstart-theming")).toBeDefined()
	expect(quickstartStories.getById("quickstart-journeys")).toBeDefined()
end)

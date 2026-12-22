local JestGlobals = require("@pkg/JestGlobals")
local Storyteller = require("@pkg/Storyteller")

local createLoadedStorybook = require("./createLoadedStorybook")
local createStorybookDiscoveryReconciler = require("./createStorybookDiscoveryReconciler")
local types = require("@root/types")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

type LoadedStorybook = Storyteller.LoadedStorybook
type StorybookDiscoveryReconciler = types.StorybookDiscoveryReconciler
type UnavailableStorybook = Storyteller.UnavailableStorybook

local storyRoot: Folder
local storybook: LoadedStorybook
local orphan: ModuleScript
local events: { string }
local reconciler: StorybookDiscoveryReconciler

beforeEach(function()
	storyRoot = Instance.new("Folder")
	storybook = createLoadedStorybook()
	storybook.name = "Example"
	storybook.storyRoots = { storyRoot }

	orphan = Instance.new("ModuleScript")
	orphan.Name = "Orphan.story"

	events = {}
	reconciler = createStorybookDiscoveryReconciler({
		onAvailableAdded = function(added)
			table.insert(events, `available+:{added.name}`)
		end,
		onAvailableUpdated = function(updated)
			table.insert(events, `available~:{updated.name}`)
		end,
		onAvailableRemoved = function(source)
			table.insert(events, `available-:{source.Name}`)
		end,
		onUnavailableAdded = function(added)
			table.insert(events, `unavailable+:{added.storybook.name}`)
		end,
		onUnavailableRemoved = function(source)
			table.insert(events, `unavailable-:{source.Name}`)
		end,
		onOrphanAdded = function(storyModule)
			table.insert(events, `orphan+:{storyModule.Name}`)
		end,
		onOrphanRemoved = function(storyModule)
			table.insert(events, `orphan-:{storyModule.Name}`)
		end,
	})
end)

afterEach(function()
	reconciler.destroy()
	storybook.source:Destroy()
	orphan:Destroy()
	storyRoot:Destroy()
end)

test("adds and removes available storybooks, unavailable storybooks, and orphans", function()
	local brokenSource = Instance.new("ModuleScript")
	brokenSource.Name = "Broken.storybook"
	local unavailable: UnavailableStorybook = {
		storybook = {
			name = "Broken",
			source = brokenSource,
			storyRoots = {},
		},
		problem = "syntax error",
	}

	reconciler.reconcile({
		available = { storybook },
		unavailable = { unavailable },
		orphanedStories = { orphan },
	})

	expect(events).toEqual({
		"available+:Example",
		"unavailable+:Broken",
		"orphan+:Orphan.story",
	})
	expect(reconciler.getAvailableStorybook(storybook.source)).toBe(storybook)
	expect(reconciler.getUnavailableStorybook(brokenSource)).toBe(unavailable)

	table.clear(events)
	reconciler.reconcile({
		available = {},
		unavailable = {},
		orphanedStories = {},
	})

	expect(events).toEqual({
		`available-:{storybook.source.Name}`,
		"unavailable-:Broken.storybook",
		"orphan-:Orphan.story",
	})
	expect(reconciler.getAvailableStorybook(storybook.source)).toBeNil()
	expect(reconciler.getUnavailableStorybook(brokenSource)).toBeNil()

	brokenSource:Destroy()
end)

test("watches story roots for available storybooks and stops watching on removal or destroy", function()
	reconciler.reconcile({
		available = { storybook },
		unavailable = {},
		orphanedStories = {},
	})
	table.clear(events)

	local story = Instance.new("ModuleScript")
	story.Name = "Button.story"
	story.Parent = storyRoot
	task.wait()

	expect(events).toEqual({ "available~:Example" })

	table.clear(events)
	reconciler.reconcile({
		available = {},
		unavailable = {},
		orphanedStories = {},
	})
	table.clear(events)

	local afterRemoval = Instance.new("ModuleScript")
	afterRemoval.Name = "Ignored.story"
	afterRemoval.Parent = storyRoot
	task.wait()

	expect(events).toEqual({})
end)

test(
	"removes the old entry before adding the new one when a storybook transitions between available and unavailable",
	function()
		reconciler.reconcile({
			available = { storybook },
			unavailable = {},
			orphanedStories = {},
		})
		table.clear(events)

		local unavailable: UnavailableStorybook = {
			storybook = storybook,
			problem = "failed to load",
		}
		reconciler.reconcile({
			available = {},
			unavailable = { unavailable },
			orphanedStories = {},
		})

		expect(events).toEqual({
			`available-:{storybook.source.Name}`,
			"unavailable+:Example",
		})
		expect(reconciler.getAvailableStorybook(storybook.source)).toBeNil()
		expect(reconciler.getUnavailableStorybook(storybook.source)).toBe(unavailable)
	end
)

test("re-watches roots and notifies when a storybook updates its storyRoots", function()
	reconciler.reconcile({
		available = { storybook },
		unavailable = {},
		orphanedStories = {},
	})
	table.clear(events)

	local nextRoot = Instance.new("Folder")
	local updatedStorybook: LoadedStorybook = {
		name = storybook.name,
		source = storybook.source,
		storyRoots = { nextRoot },
	}
	reconciler.reconcile({
		available = { updatedStorybook },
		unavailable = {},
		orphanedStories = {},
	})

	expect(events).toEqual({ "available~:Example" })

	table.clear(events)
	local story = Instance.new("ModuleScript")
	story.Name = "Card.story"
	story.Parent = nextRoot
	task.wait()

	expect(events).toEqual({ "available~:Example" })

	nextRoot:Destroy()
end)

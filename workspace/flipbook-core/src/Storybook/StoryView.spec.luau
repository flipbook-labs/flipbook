local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local AppMode = require("@root/Enums/AppMode")
local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local StoryView = require("./StoryView")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createLoadedStorybook = require("@root/Storybook/createLoadedStorybook")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local act = ReactRoblox.act
local e = React.createElement

--[[
	Storyteller loads Story modules asynchronously, and after an edit it waits
	for a short quiet period (0.3 seconds) before it reloads. The test polls
	for each expected change instead of waiting a fixed time. The timeout is
	well past the quiet period, and if it passes, the `expect` after the poll
	reports the failure.
]]
local POLL_INTERVAL_SECONDS = 0.1
local POLL_TIMEOUT_SECONDS = 3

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

-- Each version counts how many times the module has run in its `Evaluations`
-- attribute, so the test can tell whether Storyteller loaded it again.
local function createStorySource(frameName: string): string
	return string.format(
		[[
script:SetAttribute("Evaluations", (script:GetAttribute("Evaluations") or 0) + 1)

return {
	story = function(storyContainer, _props)
		local frame = Instance.new("Frame")
		frame.Name = "%s"
		frame.Parent = storyContainer
		return function()
			frame:Destroy()
		end
	end,
}
]],
		frameName
	)
end

local function findNotice(): GuiObject?
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("GuiObject") and descendant:HasTag("data-testid=story-problem-notice") then
			return descendant
		end
	end
	return nil
end

local function hasTextContaining(text: string): boolean
	for _, descendant in container:GetDescendants() do
		-- The error can be syntax highlighted with rich text tags, which
		-- `ContentText` leaves out.
		if
			(descendant:IsA("TextLabel") or descendant:IsA("TextBox")) and descendant.ContentText:find(text, 1, true)
		then
			return true
		end
	end
	return false
end

local function waitUntil(predicate: () -> boolean)
	local elapsed = 0
	while not predicate() and elapsed < POLL_TIMEOUT_SECONDS do
		act(function()
			task.wait(POLL_INTERVAL_SECONDS)
		end)
		elapsed += POLL_INTERVAL_SECONDS
	end
end

local function renderStory(storyModule: ModuleScript): createFlipbookStore.FlipbookStore
	local plugin = MockPlugin.new()
	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = plugin,
	})
	store.story.openStory(storyModule, createLoadedStorybook())

	act(function()
		root:render(e(ContextProviders, {
			plugin = plugin,
			store = store,
		}, {
			StoryView = e(StoryView),
		}))
	end)

	return store
end

test("keeps the last working Story and shows the error when an edit fails to load", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Live.story"
	storyModule.Source = createStorySource("FirstVersion")
	storyModule.Parent = container

	renderStory(storyModule)
	waitUntil(function()
		return container:FindFirstChild("FirstVersion", true) ~= nil
	end)
	local firstVersion = container:FindFirstChild("FirstVersion", true)
	expect(firstVersion).toBeDefined()
	expect(findNotice()).toBeUndefined()

	storyModule.Source = "return {"
	waitUntil(function()
		return findNotice() ~= nil
	end)
	expect(findNotice()).toBeDefined()
	-- The same frame, so the Story stayed mounted rather than mounting again.
	expect(container:FindFirstChild("FirstVersion", true)).toBe(firstVersion)
	-- The last working version stayed loaded, rather than the module running again.
	expect(storyModule:GetAttribute("Evaluations")).toBe(1)

	storyModule.Source = createStorySource("SecondVersion")
	waitUntil(function()
		return container:FindFirstChild("SecondVersion", true) ~= nil
	end)
	expect(container:FindFirstChild("SecondVersion", true)).toBeDefined()
	expect(findNotice()).toBeUndefined()
end)

test("loads the open Story again when it is refreshed", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Refreshed.story"
	storyModule.Source = createStorySource("Refreshed")
	storyModule.Parent = container

	local store = renderStory(storyModule)
	waitUntil(function()
		return container:FindFirstChild("Refreshed", true) ~= nil
	end)
	expect(storyModule:GetAttribute("Evaluations")).toBe(1)

	act(function()
		store.story.refreshStory()
	end)
	waitUntil(function()
		return storyModule:GetAttribute("Evaluations") == 2
	end)
	expect(storyModule:GetAttribute("Evaluations")).toBe(2)
	expect(container:FindFirstChild("Refreshed", true)).toBeDefined()
end)

test("recovers a Story that failed to load once it is refreshed", function()
	--[[
		The module fails while its `IsBroken` attribute is set. Clearing an
		attribute doesn't change the module's Source, so Storyteller has no edit
		to reload on, and only a refresh loads it again.
	]]
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Recovering.story"
	storyModule.Source = `if script:GetAttribute("IsBroken") then error("broken on purpose") end\n`
		.. createStorySource("Recovered")
	storyModule:SetAttribute("IsBroken", true)
	storyModule.Parent = container

	local store = renderStory(storyModule)
	waitUntil(function()
		return hasTextContaining("broken on purpose")
	end)
	expect(hasTextContaining("broken on purpose")).toBe(true)
	expect(container:FindFirstChild("Recovered", true)).toBeUndefined()

	storyModule:SetAttribute("IsBroken", nil)
	act(function()
		store.story.refreshStory()
	end)
	waitUntil(function()
		return container:FindFirstChild("Recovered", true) ~= nil
	end)
	expect(container:FindFirstChild("Recovered", true)).toBeDefined()
	expect(hasTextContaining("broken on purpose")).toBe(false)
end)

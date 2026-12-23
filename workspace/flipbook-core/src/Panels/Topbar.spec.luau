local CoreGui = game:GetService("CoreGui")

local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local AppMode = require("@root/Enums/AppMode")
local ContextProviders = require("@root/Common/ContextProviders")
local MockPlugin = require("@root/Testing/MockPlugin")
local Topbar = require("./Topbar")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createLoadedStorybook = require("@root/Storybook/createLoadedStorybook")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local TEST_ID = "topbar-spec"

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

local function findTopbar(): GuiObject
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("GuiObject") and descendant:HasTag(`data-testid={TEST_ID}`) then
			return descendant
		end
	end

	error("Topbar did not render")
end

local function renderTopbarHeight(topbarInset: Rect?): number
	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Topbar = React.createElement(Topbar, {
				topbarInset = topbarInset,
				testId = TEST_ID,
			}),
		}))
	end)

	return findTopbar().Size.Y.Offset
end

local function insetWithHeight(height: number): Rect
	return Rect.new(Vector2.new(120, height - 58), Vector2.new(900, height))
end

test("grows to fill a topbar inset taller than its usual height", function()
	expect(renderTopbarHeight(insetWithHeight(200))).toBe(200)
end)

test("keeps its usual height when the topbar inset is shorter", function()
	local usualHeight = renderTopbarHeight(nil)

	expect(renderTopbarHeight(insetWithHeight(10))).toBe(usualHeight)
end)

test("configures InputSink, CompactTopbar StyleQuery, and badge hiding rule", function()
	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = MockPlugin.new(),
		}, {
			Topbar = React.createElement(Topbar, {
				showDevBadge = true,
				testId = TEST_ID,
			}),
		}))
	end)

	local topbar = findTopbar()
	expect(topbar.InputSink).toBe(Enum.InputSink.All)

	local query = topbar:FindFirstChild("CompactTopbar")
	assert(query and query:IsA("StyleQuery"), "expected CompactTopbar StyleQuery child")
	expect(query:GetCondition("MaxSize")).toBe(Vector2.new(520, math.huge))

	local sheet = topbar:FindFirstChildOfClass("StyleSheet")
	local link = topbar:FindFirstChildOfClass("StyleLink")
	assert(sheet ~= nil, "expected Topbar StyleSheet")
	assert(link ~= nil, "expected Topbar StyleLink")
	expect(link.StyleSheet).toBe(sheet)

	local rule = sheet:FindFirstChild("HideBadgesWhenCompact")
	assert(rule and rule:IsA("StyleRule"), "expected HideBadgesWhenCompact StyleRule")
	expect(rule.SelectorError).toBe("")
	expect(rule.Selector).toBe("@CompactTopbar >> .flipbook-topbar-badges")
	expect(rule:GetProperty("Visible")).toBe(false)

	local badgeCluster = topbar:FindFirstChild("BadgeCluster", true)
	assert(badgeCluster and badgeCluster:IsA("GuiObject"), "expected BadgeCluster GuiObject")
	expect(badgeCluster:HasTag("flipbook-topbar-badges")).toBe(true)
end)

test("toggles Interactable on story action groups with story selection", function()
	local plugin = MockPlugin.new()
	local store = createFlipbookStore({
		mode = AppMode.PluginWidget,
		plugin = plugin,
	})
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Sample.story"

	act(function()
		root:render(React.createElement(ContextProviders, {
			plugin = plugin,
			store = store,
		}, {
			Topbar = React.createElement(Topbar, {
				testId = TEST_ID,
			}),
		}))
	end)

	local topbar = findTopbar()
	local zoomGroup = topbar:FindFirstChild("Zoom", true)
	local viewsGroup = topbar:FindFirstChild("Views", true)
	assert(zoomGroup and zoomGroup:IsA("GuiObject"), "expected Zoom GuiObject")
	assert(viewsGroup and viewsGroup:IsA("GuiObject"), "expected Views GuiObject")

	expect(zoomGroup.Interactable).toBe(false)
	expect(viewsGroup.Interactable).toBe(false)

	act(function()
		store.story.openStory(storyModule, createLoadedStorybook())
	end)

	expect(zoomGroup.Interactable).toBe(true)
	expect(viewsGroup.Interactable).toBe(true)

	storyModule:Destroy()
end)

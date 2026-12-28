local StarterGui = game:GetService("StarterGui")

local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local FlipbookTelemetry = require("@workspace/flipbook-telemetry/src")
local Foundation = require("@rbxpkg/Foundation")
local JestGlobals = require("@pkg/JestGlobals")
local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")
local MockPlugin = require("@root/Testing/MockPlugin")
local TreeView = require("@root/TreeView/TreeView")
local createFlipbookStore = require("@root/FlipbookStore/createFlipbookStore")
local createTreeNodeStore = require("@root/TreeView/createTreeNodeStore")
local types = require("@root/TreeView/types")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local container: ScreenGui
local root: ReactRoblox.RootType

beforeEach(function()
	container = Instance.new("ScreenGui")
	container.Parent = StarterGui
	root = ReactRoblox.createRoot(container)
end)

afterEach(function()
	act(function()
		root:unmount()
	end)
	container:Destroy()
end)

local function createTestStore()
	local telemetry = FlipbookTelemetry.create({
		context = {
			buildVersion = "0.0.0",
			buildChannel = "dev",
			buildHash = "test",
		},
		disabled = true,
		transport = function() end,
	})

	return createFlipbookStore({
		mode = FlipbookRuntime.AppMode.EmbeddedClient,
		plugin = MockPlugin.new(),
		telemetry = telemetry,
	})
end

test("gives TreeView and nested TreeNode child lists full-width automatic-height layout", function()
	local treeRoot = createTreeNodeStore()
	treeRoot.setName("<root>")

	local storybook = createTreeNodeStore()
	storybook.setName("Example Storybook")
	storybook.setIcon(types.TreeNodeIcon.Storybook)
	storybook.setIsExpanded(true)
	storybook.parentTo(treeRoot)

	local story = createTreeNodeStore()
	story.setName("MyStory")
	story.setIcon(types.TreeNodeIcon.Story)
	story.parentTo(storybook)

	local store = createTestStore()

	act(function()
		root:render(React.createElement(Foundation.FoundationProvider, {
			colorMode = "Dark" :: Foundation.ColorMode,
			overlayGui = container :: GuiBase2d,
		}, {
			Store = React.createElement(FlipbookStoreContext.Provider, {
				store = store,
			}, {
				TreeView = React.createElement(TreeView, {
					root = treeRoot,
				}),
			}),
		}))
	end)

	local treeViewFrame = container:FindFirstChild("TreeView", true)
	assert(treeViewFrame and treeViewFrame:IsA("GuiObject"), "expected TreeView GuiObject to mount")

	local childrenFrame = treeViewFrame:FindFirstChild("Children", true)
	assert(childrenFrame and childrenFrame:IsA("GuiObject"), "expected expanded TreeNode Children GuiObject to mount")

	local nestedTitle = childrenFrame:FindFirstChild("Title", true)
	assert(nestedTitle and nestedTitle:IsA("TextLabel"), "expected nested story Title label to mount")
	expect(nestedTitle.Text).toBe("MyStory")

	expect(treeViewFrame:HasTag("auto-y")).toBe(true)
	expect(treeViewFrame:HasTag("col")).toBe(true)
	expect(treeViewFrame:HasTag("size-full-0")).toBe(true)
	expect(treeViewFrame:HasTag("auto-xy")).toBe(false)

	expect(childrenFrame:HasTag("auto-y")).toBe(true)
	expect(childrenFrame:HasTag("col")).toBe(true)
	expect(childrenFrame:HasTag("size-full-0")).toBe(true)
	expect(childrenFrame:HasTag("auto-xy")).toBe(false)
end)

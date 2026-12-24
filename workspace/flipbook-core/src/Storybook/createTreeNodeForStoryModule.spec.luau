local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local JestGlobals = require("@pkg/JestGlobals")

local TreeView = require("@root/TreeView")
local createTreeNodeForStoryModule = require("./createTreeNodeForStoryModule")

local createLoadedStorybook = FlipbookStoryteller.createLoadedStorybook
local expect = JestGlobals.expect
local test = JestGlobals.test

local function emptyStory()
	return nil
end

test("creates a leaf while story metadata is loading", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Button.story"

	local node = createTreeNodeForStoryModule(storyModule)

	expect(node.getName()).toBe("Button")
	expect(node.getIcon()).toBe(TreeView.TreeNodeIcon.Story)
	expect(node.getStoryId()).toBeUndefined()
end)

test("keeps single-story modules as one leaf", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Button.story"

	local node = createTreeNodeForStoryModule(storyModule, {
		status = "Loaded",
		name = "Buttons",
		stories = {
			{
				id = "default",
				name = "Primary",
				story = emptyStory,
				source = storyModule,
				storybook = createLoadedStorybook(),
			},
		},
	})

	expect(node.getName()).toBe("Button")
	expect(node.getIcon()).toBe(TreeView.TreeNodeIcon.Story)
	expect(node.getStoryId()).toBe("default")
	expect(#node.getChildren()).toBe(0)
end)

test("creates an ordered group for multi-story modules", function()
	local storyModule = Instance.new("ModuleScript")
	storyModule.Name = "Button.story"
	local storybook = createLoadedStorybook()

	local node = createTreeNodeForStoryModule(storyModule, {
		status = "Loaded",
		name = "Buttons",
		stories = {
			{
				id = "secondary",
				name = "Secondary",
				story = emptyStory,
				source = storyModule,
				storybook = storybook,
			},
			{
				id = "primary",
				name = "Primary",
				story = emptyStory,
				source = storyModule,
				storybook = storybook,
			},
		},
	})
	local children = node.getChildren()

	expect(node.getName()).toBe("Buttons")
	expect(node.getIcon()).toBe(TreeView.TreeNodeIcon.Folder)
	expect(children[1].getName()).toBe("Secondary")
	expect(children[1].getStoryId()).toBe("secondary")
	expect(children[1].getOrder()).toBe(1)
	expect(children[2].getName()).toBe("Primary")
	expect(children[2].getStoryId()).toBe("primary")
	expect(children[2].getOrder()).toBe(2)
end)

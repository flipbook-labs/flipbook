local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local JestGlobals = require("@pkg/JestGlobals")
local Storyteller = require("@pkg/Storyteller")

local TreeView = require("@root/TreeView")
local syncStoryNodes = require("./syncStoryNodes")

local createLoadedStorybook = FlipbookStoryteller.createLoadedStorybook

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

type LoadedStorybook = Storyteller.LoadedStorybook
type TreeNodeStore = TreeView.TreeNodeStore

local storyRoot: Folder
local storybook: LoadedStorybook
local storybookNode: TreeNodeStore

local function addModule(parent: Instance, name: string): ModuleScript
	local module = Instance.new("ModuleScript")
	module.Name = name
	module.Parent = parent
	return module
end

local function getPaths(): { string }
	local paths = {}
	for _, descendant in storybookNode.getDescendants() do
		table.insert(paths, descendant.getPath())
	end
	table.sort(paths)
	return paths
end

beforeEach(function()
	storyRoot = Instance.new("Folder")
	storybook = createLoadedStorybook()
	storybook.storyRoots = { storyRoot }

	storybookNode = TreeView.createTreeNodeStore()
	storybookNode.setName("Storybook")
end)

afterEach(function()
	storyRoot:Destroy()
end)

test("adds a row for each Story, inside a row for each folder above it", function()
	addModule(storyRoot, "Button.story")
	local folder = Instance.new("Folder")
	folder.Name = "Forms"
	folder.Parent = storyRoot
	addModule(folder, "Input.story")

	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({ "Storybook/Button", "Storybook/Forms", "Storybook/Forms/Input" })
end)

test("adds a Story that appears after the rows were built", function()
	addModule(storyRoot, "Button.story")
	syncStoryNodes(storybookNode, storybook)

	addModule(storyRoot, "Later.story")
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({ "Storybook/Button", "Storybook/Later" })
end)

test("removes a Story that's gone, along with folders it leaves empty", function()
	addModule(storyRoot, "Button.story")
	local folder = Instance.new("Folder")
	folder.Name = "Forms"
	folder.Parent = storyRoot
	local input = addModule(folder, "Input.story")
	syncStoryNodes(storybookNode, storybook)

	input:Destroy()
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({ "Storybook/Button" })
end)

test("renames the row for a renamed Story and keeps it selected", function()
	local button = addModule(storyRoot, "Button.story")
	syncStoryNodes(storybookNode, storybook)
	local row = storybookNode.getChildren()[1]
	row.setIsSelected(true)

	button.Name = "PrimaryButton.story"
	syncStoryNodes(storybookNode, storybook)

	expect(storybookNode.getChildren()).toEqual({ row })
	expect(row.getName()).toBe("PrimaryButton")
	expect(row.getIsSelected()).toBe(true)
end)

test("removes the row for a module renamed so it's no longer a Story", function()
	local button = addModule(storyRoot, "Button.story")
	syncStoryNodes(storybookNode, storybook)

	button.Name = "Button"
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({})
end)

test("keeps a surviving parent Story when a child Story beneath it is removed", function()
	local parentStory = addModule(storyRoot, "Parent.story")
	local childStory = addModule(parentStory, "Child.story")
	syncStoryNodes(storybookNode, storybook)

	childStory:Destroy()
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({ "Storybook/Parent" })
end)

test("keeps a child Story when its parent Story is renamed to a non-Story", function()
	local parentStory = addModule(storyRoot, "Parent.story")
	local childStory = addModule(parentStory, "Child.story")
	syncStoryNodes(storybookNode, storybook)

	local parentRow = storybookNode.getChildren()[1]
	local childRow = parentRow.getChildren()[1]
	childRow.setIsSelected(true)

	parentStory.Name = "Parent"
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({ "Storybook/Parent", "Storybook/Parent/Child" })
	expect(parentRow.getIcon()).toBe(TreeView.TreeNodeIcon.Folder)
	expect(childRow.getIsSelected()).toBe(true)

	parentStory.Name = "Parent.story"
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({ "Storybook/Parent", "Storybook/Parent/Child" })
	expect(parentRow.getIcon()).toBe(TreeView.TreeNodeIcon.Story)
	expect(childStory.Parent).toBe(parentStory)
end)

test("does not duplicate rows when overlapping storyRoots return the same Story twice", function()
	local folder = Instance.new("Folder")
	folder.Name = "Forms"
	folder.Parent = storyRoot
	addModule(folder, "Input.story")
	storybook.storyRoots = { storyRoot, folder }

	syncStoryNodes(storybookNode, storybook)
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({ "Storybook/Input" })
end)

test("reparents surviving rows and prunes stale folders when storyRoots narrows to a child folder", function()
	local forms = Instance.new("Folder")
	forms.Name = "Forms"
	forms.Parent = storyRoot
	local button = addModule(forms, "Button.story")

	local inputs = Instance.new("Folder")
	inputs.Name = "Inputs"
	inputs.Parent = forms
	addModule(inputs, "TextBox.story")

	syncStoryNodes(storybookNode, storybook)

	local buttonRow = storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == button
	end)
	local inputsRow = storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == inputs
	end)
	assert(buttonRow, "expected Button row")
	assert(inputsRow, "expected Inputs folder row")
	buttonRow.setIsSelected(true)
	inputsRow.setIsExpanded(true)

	addModule(forms, "New.story")
	storybook.storyRoots = { forms }
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({
		"Storybook/Button",
		"Storybook/Inputs",
		"Storybook/Inputs/TextBox",
		"Storybook/New",
	})
	expect(storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == button
	end)).toBe(buttonRow)
	expect(buttonRow.getIsSelected()).toBe(true)
	expect(storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == inputs
	end)).toBe(inputsRow)
	expect(inputsRow.getIsExpanded()).toBe(true)
end)

test("reparents surviving rows under new folders when storyRoots widens to a parent folder", function()
	local forms = Instance.new("Folder")
	forms.Name = "Forms"
	forms.Parent = storyRoot
	local button = addModule(forms, "Button.story")

	local inputs = Instance.new("Folder")
	inputs.Name = "Inputs"
	inputs.Parent = forms
	addModule(inputs, "TextBox.story")

	storybook.storyRoots = { forms }
	syncStoryNodes(storybookNode, storybook)

	local buttonRow = storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == button
	end)
	local inputsRow = storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == inputs
	end)
	assert(buttonRow, "expected Button row")
	assert(inputsRow, "expected Inputs folder row")
	buttonRow.setIsSelected(true)
	inputsRow.setIsExpanded(true)

	addModule(forms, "New.story")
	storybook.storyRoots = { storyRoot }
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({
		"Storybook/Forms",
		"Storybook/Forms/Button",
		"Storybook/Forms/Inputs",
		"Storybook/Forms/Inputs/TextBox",
		"Storybook/Forms/New",
	})
	expect(storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == button
	end)).toBe(buttonRow)
	expect(buttonRow.getIsSelected()).toBe(true)
	expect(storybookNode.findFirstDescendant(function(node)
		return node.getInstance() == inputs
	end)).toBe(inputsRow)
	expect(inputsRow.getIsExpanded()).toBe(true)
end)

test("reparents rows and removes stale folders when an overlapping child root is added", function()
	addModule(storyRoot, "Top.story")
	local forms = Instance.new("Folder")
	forms.Name = "Forms"
	forms.Parent = storyRoot
	addModule(forms, "Button.story")

	syncStoryNodes(storybookNode, storybook)
	expect(getPaths()).toEqual({
		"Storybook/Forms",
		"Storybook/Forms/Button",
		"Storybook/Top",
	})

	storybook.storyRoots = { storyRoot, forms }
	syncStoryNodes(storybookNode, storybook)

	expect(getPaths()).toEqual({
		"Storybook/Button",
		"Storybook/Top",
	})
end)

local JestGlobals = require("@pkg/JestGlobals")

local collectSearchRoots = require("./collectSearchRoots")
local virtualCursor = require("@root/input/virtualCursor")

local expect = JestGlobals.expect
local test = JestGlobals.test

test("returns an empty list when there is no Story container", function()
	local host = Instance.new("Folder")
	local overlay = Instance.new("Frame")
	overlay.Parent = host

	expect(collectSearchRoots(nil, host)).toEqual({})

	host:Destroy()
end)

test("includes the Story container and sibling overlays while skipping ancestors and the virtual cursor", function()
	local widget = Instance.new("Folder")

	local appChrome = Instance.new("Frame")
	appChrome.Name = "AppChrome"
	appChrome.Parent = widget

	local storyContainer = Instance.new("Frame")
	storyContainer.Name = "StoryContainer"
	storyContainer.Parent = appChrome

	local modalOverlay = Instance.new("Frame")
	modalOverlay.Name = "ModalOverlay"
	modalOverlay.Parent = widget

	local cursorOverlay = Instance.new("Frame")
	cursorOverlay.Name = virtualCursor.OVERLAY_NAME
	cursorOverlay.Parent = widget

	local roots = collectSearchRoots(storyContainer, nil, widget, widget)

	expect(roots).toEqual({ storyContainer, modalOverlay })

	widget:Destroy()
end)

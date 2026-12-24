local UserInputService = game:GetService("UserInputService")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local JestGlobals = require("@pkg/JestGlobals")

local constants = require("@workspace/flipbook-core/src/constants")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")
local mountJourney = require("@workspace/test-runner/src/studio/mountJourney")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local COLLAPSED_CONTROLS_HEIGHT = constants.CONTROLS_COLLAPSED_HEIGHT

local currentJourney: mountJourney.Journey?
local journey: mountJourney.Journey

beforeEach(function()
	currentJourney = nil
	local mounted = mountJourney()
	currentJourney = mounted
	journey = mounted
end)

afterEach(function()
	if currentJourney then
		local mounted = currentJourney
		currentJourney = nil
		mounted.destroy()
	end
end)

test("resize, snap-to-close, and toggle the sidebar", function()
	local sidebar = journey.waitFor("#SidebarWrapper")
	local initialWidth = sidebar.AbsoluteSize.X

	-- Drag wider smoothly and verify 1:1 tracking and clean release.
	journey.drag("#SidebarWrapper > #Right", Vector2.new(100, 0), 0.7)
	local widenedWidth = sidebar.AbsoluteSize.X
	expect(math.abs(widenedWidth - (initialWidth + 100))).toBeLessThanOrEqual(4)

	-- Shrinking the host container clamps the sidebar to preserve minRemainingSize,
	-- and growing it back restores the desired width.
	local widget = getTestWidget()
	local journeyRoot = widget:FindFirstChild("Journey") :: Frame
	journeyRoot.Size = UDim2.new(0, 480, 1, 0)
	journey.settle()
	expect(sidebar.AbsoluteSize.X).toBeLessThanOrEqual(480 - constants.SIDEBAR_MIN_REMAINING_WIDTH)

	journeyRoot.Size = UDim2.fromScale(1, 1)
	journey.settle()
	expect(math.abs(sidebar.AbsoluteSize.X - widenedWidth)).toBeLessThanOrEqual(4)

	-- Moving the pointer after release must not keep resizing.
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	local afterReleasePos = Vector2.new(widenedWidth + 80, 140)
	FlipbookJourneys.virtualCursor.moveTo(widget, afterReleasePos)
	virtualInput:SendMousePosition(afterReleasePos)
	task.wait(0.1)
	expect(math.abs(sidebar.AbsoluteSize.X - widenedWidth)).toBeLessThanOrEqual(2)

	-- Drag past minSize to snap the sidebar closed.
	journey.drag("#SidebarWrapper > #Right", Vector2.new(-(widenedWidth - 20), 0), 0.9)
	expect(sidebar.AbsoluteSize.X).toBe(0)
	expect(journey.hasText("Example Storybook")).toBe(false)

	-- Reopen and collapse using the topbar toggle button.
	journey.click("#SidebarToggle >> #Icon")
	expect(sidebar.AbsoluteSize.X).toBeGreaterThanOrEqual(constants.SIDEBAR_MIN_WIDTH)
	journey.waitForText("Example Storybook")

	journey.click("#SidebarToggle >> #Icon")
	expect(sidebar.AbsoluteSize.X).toBe(0)
	expect(journey.hasText("Example Storybook")).toBe(false)

	journey.click("#SidebarToggle >> #Icon")
	expect(sidebar.AbsoluteSize.X).toBeGreaterThanOrEqual(constants.SIDEBAR_MIN_WIDTH)
	journey.waitForText("Example Storybook")
end)

test("resize, snap-to-close, and toggle the controls panel", function()
	journey.clickText("Example Storybook")
	journey.clickText("Functional")
	journey.waitForText("Functional Story", "TextLabel")

	local handle = journey.waitFor("#Top")
	local controlsPanel = handle.Parent :: GuiObject
	local initialHeight = controlsPanel.AbsoluteSize.Y

	-- Drag upward smoothly to grow the controls panel.
	journey.drag("#Top", Vector2.new(0, -90), 0.7)
	local expandedHeight = controlsPanel.AbsoluteSize.Y
	expect(math.abs(expandedHeight - (initialHeight + 90))).toBeLessThanOrEqual(4)

	-- Drag downward past minHeight to snap the controls panel closed.
	journey.drag("#Top", Vector2.new(0, expandedHeight - 16), 0.9)
	expect(controlsPanel.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(#journey.query('TextBox[PlaceholderText = "Enter text..."]')).toBe(0)

	-- Reopen and collapse using the chevron toggle button.
	journey.click("#CollapseToggle >> #Icon")
	expect(controlsPanel.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	expect(#journey.query('TextBox[PlaceholderText = "Enter text..."]')).toBe(1)

	journey.click("#CollapseToggle >> #Icon")
	expect(controlsPanel.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(#journey.query('TextBox[PlaceholderText = "Enter text..."]')).toBe(0)

	-- Clicking the Controls tab while collapsed also reopens the drawer.
	journey.click('#TabsWrapper >> TextLabel[Text = "Controls"]')
	expect(controlsPanel.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	expect(#journey.query('TextBox[PlaceholderText = "Enter text..."]')).toBe(1)

	journey.click("#CollapseToggle >> #Icon")
	expect(controlsPanel.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(#journey.query('TextBox[PlaceholderText = "Enter text..."]')).toBe(0)

	-- Drag the collapsed header handle back upward to reopen.
	journey.drag("#Top", Vector2.new(0, -140), 0.8)
	expect(controlsPanel.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	expect(#journey.query('TextBox[PlaceholderText = "Enter text..."]')).toBe(1)
end)

test("clicking another tab while a multi-tab drawer is collapsed reopens it", function()
	journey.clickText("Example Storybook")
	journey.clickText("JourneyDemo")
	journey.waitForText("Hello, Guest!", "TextLabel")

	local handle = journey.waitFor("#Top")
	local drawer = handle.Parent :: GuiObject

	-- Snap the 2-tab drawer closed, then click the inactive Journeys tab.
	journey.drag("#Top", Vector2.new(0, drawer.AbsoluteSize.Y - 16), 0.8)
	expect(drawer.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(journey.hasText("defaultGreeting")).toBe(false)

	journey.click('#TabsWrapper >> TextLabel[Text = "Journeys (2)"]')
	expect(drawer.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	journey.waitForText("Play")

	-- Collapse via the chevron, then click Controls to reopen and switch back.
	journey.click("#CollapseToggle >> #Icon")
	expect(drawer.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(journey.hasText("Play")).toBe(false)

	journey.click('#TabsWrapper >> TextLabel[Text = "Controls"]')
	expect(drawer.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	journey.waitForText("defaultGreeting")
end)

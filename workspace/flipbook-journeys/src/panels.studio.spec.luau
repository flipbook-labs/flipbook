local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local JestGlobals = require("@pkg/JestGlobals")
local ReactRoblox = require("@pkg/ReactRoblox")

local clickAsync = require("@workspace/test-runner/src/studio/clickAsync")
local constants = require("@workspace/flipbook-core/src/constants")
local getTestWidget = require("@workspace/test-runner/src/studio/getTestWidget")
local mountJourney = require("./mountJourney")

local act = ReactRoblox.act
local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local COLLAPSED_CONTROLS_HEIGHT = 48
local WIDGET_EDGE_PADDING = 4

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

local function getJourneyRoot(): Frame
	local widget = getTestWidget()
	local root = widget:FindFirstChild("Journey")
	assert(root and root:IsA("Frame"), "expected mounted Journey container inside test widget")
	return root
end

local function findSingle(selector: string): GuiObject
	local root = getJourneyRoot()
	local matches: { GuiObject } = {}
	for _, candidate in root:QueryDescendants(selector) do
		if candidate:IsA("GuiObject") then
			table.insert(matches, candidate)
		end
	end
	assert(#matches == 1, `expected 1 match for "{selector}", got {#matches}`)
	return matches[1]
end

local function hasVisiblePlaceholder(placeholder: string): boolean
	local root = getJourneyRoot()
	for _, candidate in root:QueryDescendants(`TextBox[PlaceholderText = "{placeholder}"]`) do
		if candidate:IsA("GuiObject") then
			local current: Instance? = candidate
			local visible = true
			while current and current:IsA("GuiObject") do
				if not current.Visible then
					visible = false
					break
				end
				current = current.Parent
			end
			if visible then
				return true
			end
		end
	end
	return false
end

local function clampToWidget(widget: DockWidgetPluginGui, position: Vector2): Vector2
	local maxX = math.max(WIDGET_EDGE_PADDING, widget.AbsoluteSize.X - WIDGET_EDGE_PADDING)
	local maxY = math.max(WIDGET_EDGE_PADDING, widget.AbsoluteSize.Y - WIDGET_EDGE_PADDING)
	return Vector2.new(
		math.clamp(position.X, WIDGET_EDGE_PADDING, maxX),
		math.clamp(position.Y, WIDGET_EDGE_PADDING, maxY)
	)
end

local function dragSmoothly(target: GuiObject, delta: Vector2, duration: number)
	local widget = getTestWidget()
	local virtualInput = UserInputService:CreateVirtualInput(widget)

	local startPos = target.AbsolutePosition - widget.AbsolutePosition + target.AbsoluteSize / 2
	local endPos = clampToWidget(widget, startPos + delta)

	act(function()
		virtualInput:SendMousePosition(startPos)
		task.wait(0.12)
		virtualInput:SendMouseButton(startPos, Enum.UserInputType.MouseButton1, true)
		task.wait(0.08)
	end)

	local elapsed = 0
	while elapsed < duration do
		local dt = 0
		act(function()
			dt = RunService.Heartbeat:Wait()
			elapsed += dt
			local t = math.clamp(elapsed / duration, 0, 1)
			local eased = t * t * (3 - 2 * t)
			virtualInput:SendMousePosition(startPos:Lerp(endPos, eased))
		end)
	end

	act(function()
		virtualInput:SendMousePosition(endPos)
		task.wait(0.08)
		virtualInput:SendMouseButton(endPos, Enum.UserInputType.MouseButton1, false)
		task.wait(0.15)
	end)

	journey.settle()
end

local function clickElement(target: GuiObject)
	local widget = getTestWidget()
	act(function()
		clickAsync(widget, target)
	end)
	journey.settle()
end

test("resize, snap-to-close, and toggle the sidebar", function()
	local sidebar = findSingle("#SidebarWrapper")
	local handle = findSingle("#SidebarWrapper > #Right")
	local initialWidth = sidebar.AbsoluteSize.X

	-- Drag wider smoothly and verify 1:1 tracking and clean release.
	dragSmoothly(handle, Vector2.new(100, 0), 0.7)
	local widenedWidth = sidebar.AbsoluteSize.X
	expect(math.abs(widenedWidth - (initialWidth + 100))).toBeLessThanOrEqual(4)

	-- Shrinking the host container clamps the sidebar to preserve minRemainingSize,
	-- and growing it back restores the desired width.
	local journeyRoot = getJourneyRoot()
	act(function()
		journeyRoot.Size = UDim2.new(0, 480, 1, 0)
		task.wait()
	end)
	journey.settle()
	expect(sidebar.AbsoluteSize.X).toBeLessThanOrEqual(480 - constants.SIDEBAR_MIN_REMAINING_WIDTH)

	act(function()
		journeyRoot.Size = UDim2.fromScale(1, 1)
		task.wait()
	end)
	journey.settle()
	expect(math.abs(sidebar.AbsoluteSize.X - widenedWidth)).toBeLessThanOrEqual(4)

	-- Moving the pointer after release must not keep resizing.
	local widget = getTestWidget()
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	act(function()
		virtualInput:SendMousePosition(Vector2.new(widenedWidth + 80, 140))
		task.wait(0.1)
	end)
	expect(math.abs(sidebar.AbsoluteSize.X - widenedWidth)).toBeLessThanOrEqual(2)

	-- Drag past minSize to snap the sidebar closed.
	dragSmoothly(handle, Vector2.new(-(widenedWidth - 20), 0), 0.9)
	expect(sidebar.AbsoluteSize.X).toBe(0)
	expect(journey.hasText("Example Storybook")).toBe(false)

	-- Reopen and collapse using the topbar toggle button.
	local toggleButton = findSingle("#SidebarToggle >> #Icon")
	clickElement(toggleButton)
	expect(sidebar.AbsoluteSize.X).toBeGreaterThanOrEqual(constants.SIDEBAR_MIN_WIDTH)
	journey.waitForText("Example Storybook")

	clickElement(toggleButton)
	expect(sidebar.AbsoluteSize.X).toBe(0)
	expect(journey.hasText("Example Storybook")).toBe(false)

	clickElement(toggleButton)
	expect(sidebar.AbsoluteSize.X).toBeGreaterThanOrEqual(constants.SIDEBAR_MIN_WIDTH)
	journey.waitForText("Example Storybook")
end)

test("resize, snap-to-close, and toggle the controls panel", function()
	journey.clickText("Example Storybook")
	journey.clickText("Functional")
	journey.waitForText("Functional Story", "TextLabel")

	local handle = findSingle("#Top")
	local controlsPanel = handle.Parent :: GuiObject
	local initialHeight = controlsPanel.AbsoluteSize.Y

	-- Drag upward smoothly to grow the controls panel.
	dragSmoothly(handle, Vector2.new(0, -90), 0.7)
	local expandedHeight = controlsPanel.AbsoluteSize.Y
	expect(math.abs(expandedHeight - (initialHeight + 90))).toBeLessThanOrEqual(4)

	-- Drag downward past minHeight to snap the controls panel closed.
	dragSmoothly(handle, Vector2.new(0, expandedHeight - 16), 0.9)
	expect(controlsPanel.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(hasVisiblePlaceholder("Enter text...")).toBe(false)

	-- Reopen and collapse using the chevron toggle button.
	local collapseToggle = findSingle("#CollapseToggle >> #Icon")
	clickElement(collapseToggle)
	expect(controlsPanel.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	expect(hasVisiblePlaceholder("Enter text...")).toBe(true)

	clickElement(collapseToggle)
	expect(controlsPanel.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(hasVisiblePlaceholder("Enter text...")).toBe(false)

	-- Clicking the Controls tab while collapsed also reopens the drawer.
	clickElement(findSingle('#TabsWrapper >> TextLabel[Text = "Controls"]'))
	expect(controlsPanel.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	expect(hasVisiblePlaceholder("Enter text...")).toBe(true)

	clickElement(collapseToggle)
	expect(controlsPanel.AbsoluteSize.Y).toBe(COLLAPSED_CONTROLS_HEIGHT)
	expect(hasVisiblePlaceholder("Enter text...")).toBe(false)

	-- Drag the collapsed header handle back upward to reopen.
	dragSmoothly(handle, Vector2.new(0, -140), 0.8)
	expect(controlsPanel.AbsoluteSize.Y).toBeGreaterThanOrEqual(constants.CONTROLS_MIN_HEIGHT)
	expect(hasVisiblePlaceholder("Enter text...")).toBe(true)
end)

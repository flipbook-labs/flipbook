local JestGlobals = require("@pkg/JestGlobals")

local queryShown = require("@root/selectors/queryShown")
local runStoryJourney = require("@root/runner/runStoryJourney")
local virtualCursor = require("@root/input/virtualCursor")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local host: Frame

beforeEach(function()
	host = Instance.new("Frame")
	host.Size = UDim2.fromOffset(800, 600)
end)

afterEach(function()
	virtualCursor.reset(host)
	host:Destroy()
end)

test("creates a non-blocking overlay and springs toward new target positions", function()
	virtualCursor.moveTo(host, Vector2.new(100, 120))

	local overlay = host:FindFirstChild(virtualCursor.OVERLAY_NAME) :: Frame
	expect(overlay).never.toBeNil()
	expect(overlay.Active).toBe(false)
	expect(overlay.Interactable).toBe(false)
	expect(overlay.Visible).toBe(true)

	local pointer = overlay:FindFirstChild("Pointer") :: Frame
	expect(pointer.Position).toEqual(UDim2.fromOffset(100, 120))

	-- Moving to a new target should spring smoothly rather than teleporting.
	virtualCursor.moveTo(host, Vector2.new(300, 120))
	virtualCursor.stepForTest(host, 0.03)
	expect(pointer.Position.X.Offset).toBeGreaterThan(100)
	expect(pointer.Position.X.Offset).toBeLessThan(300)

	for _ = 1, 30 do
		virtualCursor.stepForTest(host, 0.03)
	end
	expect(math.abs(pointer.Position.X.Offset - 300)).toBeLessThanOrEqual(2)
end)

test("spawns click ripples on press and drag trail dots while moving pressed", function()
	virtualCursor.press(host, Vector2.new(100, 100))

	local overlay = host:FindFirstChild(virtualCursor.OVERLAY_NAME) :: Frame
	expect(overlay:FindFirstChild("ClickRipple")).never.toBeNil()

	virtualCursor.moveTo(host, Vector2.new(220, 100))
	for _ = 1, 10 do
		virtualCursor.stepForTest(host, 0.03)
	end
	expect(overlay:FindFirstChild("DragTrail")).never.toBeNil()

	virtualCursor.release(host, Vector2.new(220, 100))
	-- Advance past effect durations so ripples and trail dots clean up.
	for _ = 1, 20 do
		virtualCursor.stepForTest(host, 0.03)
	end
	expect(overlay:FindFirstChild("ClickRipple")).toBeNil()
	expect(overlay:FindFirstChild("DragTrail")).toBeNil()
end)

test("reset removes the cursor overlay cleanly", function()
	virtualCursor.moveTo(host, Vector2.new(50, 50))
	expect(host:FindFirstChild(virtualCursor.OVERLAY_NAME)).never.toBeNil()

	virtualCursor.reset(host)
	expect(host:FindFirstChild(virtualCursor.OVERLAY_NAME)).toBeNil()
end)

test("glideToAsync snaps immediately in fast-forward mode", function()
	virtualCursor.moveTo(host, Vector2.new(50, 50))
	virtualCursor.glideToAsync(host, Vector2.new(400, 300), { isFastForward = true })

	local overlay = host:FindFirstChild(virtualCursor.OVERLAY_NAME) :: Frame
	local pointer = overlay:FindFirstChild("Pointer") :: Frame
	expect(pointer.Position).toEqual(UDim2.fromOffset(400, 300))
end)

test("excludes cursor overlay and effects from queryShown and runStoryJourney searches", function()
	local storyLabel = Instance.new("TextLabel")
	storyLabel.Name = "StoryLabel"
	storyLabel.Text = "Visible"
	storyLabel.Parent = host

	virtualCursor.press(host, Vector2.new(100, 100))
	virtualCursor.moveTo(host, Vector2.new(180, 100))
	for _ = 1, 5 do
		virtualCursor.stepForTest(host, 0.03)
	end

	local matches = queryShown.queryShown({
		host,
	}, "GuiObject")
	expect(#matches).toBe(1)
	expect(matches[1]).toBe(storyLabel)

	local observedNames: { string } = {}
	local story = {
		name = "CursorExclusion",
		story = function(props: { container: Instance })
			local label = Instance.new("TextLabel")
			label.Name = "TargetLabel"
			label.Text = "Ready"
			label.Parent = props.container
			return nil
		end,
		journeys = {
			inspect = function(j)
				virtualCursor.press(host, Vector2.new(120, 120))
				for _, guiObject in j.query("GuiObject") do
					table.insert(observedNames, guiObject.Name)
				end
			end,
		},
	}

	runStoryJourney(story, "inspect", {
		widget = (host :: unknown) :: DockWidgetPluginGui,
	})

	expect(observedNames).never.toContain(virtualCursor.OVERLAY_NAME)
	expect(observedNames).never.toContain("Pointer")
	expect(observedNames).never.toContain("ClickRipple")
	expect(observedNames).never.toContain("DragTrail")
end)

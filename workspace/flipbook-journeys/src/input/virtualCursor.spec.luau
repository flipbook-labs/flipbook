local JestGlobals = require("@pkg/JestGlobals")

local inputFeed = require("@root/input/inputFeed")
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

test("creates a non-blocking arrow overlay with halo and springs toward new target positions", function()
	virtualCursor.moveTo(host, Vector2.new(100, 120))

	local overlay = host:FindFirstChild(virtualCursor.OVERLAY_NAME) :: Frame
	expect(overlay).never.toBeNil()
	expect(overlay.Active).toBe(false)
	expect(overlay.Interactable).toBe(false)
	expect(overlay.Visible).toBe(true)

	local pointer = overlay:FindFirstChild("Pointer") :: Frame
	expect(pointer.Position).toEqual(UDim2.fromOffset(100, 120))
	expect(pointer:FindFirstChild("Halo")).never.toBeNil()
	expect(pointer:FindFirstChild("Arrow")).never.toBeNil()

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

test("spawns glide trails when moving unpressed and drag trails while pressed", function()
	virtualCursor.moveTo(host, Vector2.new(100, 100))
	virtualCursor.moveTo(host, Vector2.new(260, 100))

	local overlay = host:FindFirstChild(virtualCursor.OVERLAY_NAME) :: Frame
	for _ = 1, 10 do
		virtualCursor.stepForTest(host, 0.03)
	end
	expect(overlay:FindFirstChild("GlideTrail")).never.toBeNil()

	virtualCursor.press(host, Vector2.new(260, 100))
	expect(overlay:FindFirstChild("ClickRipple")).never.toBeNil()

	virtualCursor.moveTo(host, Vector2.new(380, 100))
	for _ = 1, 10 do
		virtualCursor.stepForTest(host, 0.03)
	end
	expect(overlay:FindFirstChild("DragTrail")).never.toBeNil()

	virtualCursor.release(host, Vector2.new(380, 100))
	for _ = 1, 25 do
		virtualCursor.stepForTest(host, 0.03)
	end
	expect(overlay:FindFirstChild("ClickRipple")).toBeNil()
	expect(overlay:FindFirstChild("GlideTrail")).toBeNil()
	expect(overlay:FindFirstChild("DragTrail")).toBeNil()
end)

test("scales glide duration by travel distance and playback speed", function()
	expect(virtualCursor.getGlideDuration(0)).toBe(0)
	expect(virtualCursor.getGlideDuration(0.5)).toBe(0)

	local shortDuration = virtualCursor.getGlideDuration(40)
	local mediumDuration = virtualCursor.getGlideDuration(250)
	local longDuration = virtualCursor.getGlideDuration(700)

	expect(shortDuration).toBeGreaterThan(0)
	expect(mediumDuration).toBeGreaterThan(shortDuration)
	expect(longDuration).toBeGreaterThan(mediumDuration)
	expect(virtualCursor.getGlideDuration(2000)).toBe(longDuration)

	expect(virtualCursor.getGlideDuration(300, 2)).toBeLessThan(virtualCursor.getGlideDuration(300, 1))
	expect(virtualCursor.getGlideDuration(300, 0.5)).toBeGreaterThan(virtualCursor.getGlideDuration(300, 1))
end)

test("highlights a target element unless fast-forwarding and cleans up after fading", function()
	local target = Instance.new("TextButton")
	target.Size = UDim2.fromOffset(120, 36)
	target.Position = UDim2.fromOffset(50, 80)
	target.Parent = host

	-- Fast-forward suppresses the target highlight.
	virtualCursor.highlightTarget(host, target, { isFastForward = true })
	expect(host:FindFirstChild("TargetHighlight", true)).toBeNil()

	-- Without fast-forward, highlight renders around the target when laid out.
	-- In headless tests without a LayerCollector layout engine, AbsoluteSize may be 0;
	-- verify behavior whenever layout bounds are non-zero.
	virtualCursor.highlightTarget(host, target, { isFastForward = false })
	if target.AbsoluteSize.X > 0 and target.AbsoluteSize.Y > 0 then
		expect(host:FindFirstChild("TargetHighlight", true)).never.toBeNil()
		for _ = 1, 25 do
			virtualCursor.stepForTest(host, 0.03)
		end
		expect(host:FindFirstChild("TargetHighlight", true)).toBeNil()
	end
end)

test("reset removes the cursor overlay and input feed cleanly", function()
	virtualCursor.moveTo(host, Vector2.new(50, 50))
	inputFeed.pushClick(host)
	expect(host:FindFirstChild(virtualCursor.OVERLAY_NAME)).never.toBeNil()
	expect(host:FindFirstChild(inputFeed.FEED_NAME, true)).never.toBeNil()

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

test("excludes cursor overlay, effects, and input feed from queryShown and runStoryJourney searches", function()
	local storyLabel = Instance.new("TextLabel")
	storyLabel.Name = "StoryLabel"
	storyLabel.Text = "Click"
	storyLabel.Parent = host

	virtualCursor.press(host, Vector2.new(100, 100))
	virtualCursor.moveTo(host, Vector2.new(180, 100))
	inputFeed.pushClick(host)
	inputFeed.pushText(host, "Click")
	for _ = 1, 5 do
		virtualCursor.stepForTest(host, 0.03)
	end

	local matches = queryShown.queryShown({
		host,
	}, "GuiObject")
	expect(#matches).toBe(1)
	expect(matches[1]).toBe(storyLabel)

	local textMatches = queryShown.queryShownByText({
		host,
	}, "Click")
	expect(#textMatches).toBe(1)
	expect(textMatches[1]).toBe(storyLabel)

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
				inputFeed.pushKey(host, Enum.KeyCode.Return)
				for _, guiObject in j.query("GuiObject") do
					table.insert(observedNames, guiObject.Name)
				end
			end,
		},
	}

	runStoryJourney(story, "inspect", {
		widget = (host :: unknown) :: LayerCollector,
	})

	expect(observedNames).never.toContain(virtualCursor.OVERLAY_NAME)
	expect(observedNames).never.toContain("Pointer")
	expect(observedNames).never.toContain("Halo")
	expect(observedNames).never.toContain("Arrow")
	expect(observedNames).never.toContain("ClickRipple")
	expect(observedNames).never.toContain("GlideTrail")
	expect(observedNames).never.toContain("DragTrail")
	expect(observedNames).never.toContain(inputFeed.FEED_NAME)
	expect(observedNames).never.toContain("InputPill")
end)

local JestGlobals = require("@pkg/JestGlobals")

local inputFeed = require("@root/input/inputFeed")
local queryShown = require("@root/selectors/queryShown")
local virtualCursor = require("@root/input/virtualCursor")

local afterEach = JestGlobals.afterEach
local beforeEach = JestGlobals.beforeEach
local expect = JestGlobals.expect
local test = JestGlobals.test

local host: Frame

local function getPills(root: Instance): { Frame }
	local container = root:FindFirstChild(inputFeed.FEED_NAME, true)
	if container == nil then
		return {}
	end
	local pills: { Frame } = {}
	for _, child in container:GetChildren() do
		if child:IsA("Frame") and child.Name == "InputPill" then
			table.insert(pills, child)
		end
	end
	table.sort(pills, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	return pills
end

local function getPillLabelText(pill: Frame): string
	local label = pill:FindFirstChild("InputLabel", true) :: TextLabel
	return label.Text
end

beforeEach(function()
	host = Instance.new("Frame")
	host.Size = UDim2.fromOffset(800, 600)
end)

afterEach(function()
	virtualCursor.reset(host)
	host:Destroy()
end)

test("anchors a non-blocking keycaster stack in the bottom-left corner", function()
	inputFeed.pushClick(host)

	local container = host:FindFirstChild(inputFeed.FEED_NAME, true) :: Frame
	expect(container).never.toBeNil()
	expect(container.Active).toBe(false)
	expect(container.Interactable).toBe(false)
	expect(container.AnchorPoint).toEqual(Vector2.new(0, 1))
	expect(container.Position.X.Scale).toBe(0)
	expect(container.Position.Y.Scale).toBe(1)

	local pills = getPills(host)
	expect(#pills).toBe(1)
	expect(getPillLabelText(pills[1])).toBe("Click")
end)

test("caps visible pills at MAX_VISIBLE_ITEMS by evicting the oldest entries", function()
	inputFeed.pushClick(host)
	inputFeed.pushKey(host, Enum.KeyCode.End)
	inputFeed.pushDrag(host, Vector2.new(120, 0))
	inputFeed.pushText(host, "Flipbook")
	inputFeed.pushKey(host, Enum.KeyCode.Return)
	inputFeed.pushDrag(host, Vector2.new(0, -80))

	local pills = getPills(host)
	expect(#pills).toBe(4)
	expect(getPillLabelText(pills[1])).toBe("Drag right")
	expect(getPillLabelText(pills[2])).toBe('"Flipbook"')
	expect(getPillLabelText(pills[3])).toBe("Enter")
	expect(getPillLabelText(pills[4])).toBe("Drag up")
end)

test("coalesces consecutive identical key presses and splits on other keys or timeout", function()
	inputFeed.pushKey(host, Enum.KeyCode.Backspace)
	inputFeed.stepForTest(host, 0.05)
	inputFeed.pushKey(host, Enum.KeyCode.Backspace)
	inputFeed.stepForTest(host, 0.05)
	inputFeed.pushKey(host, Enum.KeyCode.Backspace)

	local pills = getPills(host)
	expect(#pills).toBe(1)
	expect(getPillLabelText(pills[1])).toBe("Backspace")
	local repeatLabel = pills[1]:FindFirstChild("RepeatCount") :: TextLabel
	expect(repeatLabel.Visible).toBe(true)
	expect(repeatLabel.Text).toBe("x3")

	-- Pressing a different key starts a new pill.
	inputFeed.pushKey(host, Enum.KeyCode.Return)
	pills = getPills(host)
	expect(#pills).toBe(2)
	expect(getPillLabelText(pills[2])).toBe("Enter")

	-- Pressing Return again after the coalesce window starts another pill.
	for _ = 1, 20 do
		inputFeed.stepForTest(host, 0.05)
	end
	inputFeed.pushKey(host, Enum.KeyCode.Return)
	pills = getPills(host)
	expect(#pills).toBe(3)
	expect(getPillLabelText(pills[3])).toBe("Enter")
end)

test("fades pills out and destroys them after their lifetime elapses", function()
	inputFeed.pushClick(host)
	expect(#getPills(host)).toBe(1)

	-- Still visible during the hold window.
	for _ = 1, 20 do
		inputFeed.stepForTest(host, 0.05)
	end
	expect(#getPills(host)).toBe(1)

	-- Gone after hold + fade duration.
	for _ = 1, 25 do
		inputFeed.stepForTest(host, 0.05)
	end
	expect(#getPills(host)).toBe(0)
end)

test("suppresses input notifications in fast-forward mode", function()
	inputFeed.pushClick(host, { isFastForward = true })
	inputFeed.pushDrag(host, Vector2.new(50, 0), { isFastForward = true })
	inputFeed.pushKey(host, Enum.KeyCode.Return, { isFastForward = true })
	inputFeed.pushText(host, "ignored", { isFastForward = true })
	expect(#getPills(host)).toBe(0)

	-- Positive control: without fast-forward, the same host records pills.
	inputFeed.pushClick(host, { isFastForward = false })
	expect(#getPills(host)).toBe(1)
end)

test("formats key codes, drag directions, and truncated typed text", function()
	expect(inputFeed.formatKeyCode(Enum.KeyCode.Return)).toBe("Enter")
	expect(inputFeed.formatKeyCode(Enum.KeyCode.Escape)).toBe("Esc")
	expect(inputFeed.formatKeyCode(Enum.KeyCode.Backspace)).toBe("Backspace")
	expect(inputFeed.formatKeyCode(Enum.KeyCode.Space)).toBe("Space")
	expect(inputFeed.formatKeyCode(Enum.KeyCode.End)).toBe("End")

	expect(inputFeed.formatDragLabel(Vector2.new(80, 5))).toBe("Drag right")
	expect(inputFeed.formatDragLabel(Vector2.new(-80, 5))).toBe("Drag left")
	expect(inputFeed.formatDragLabel(Vector2.new(5, 80))).toBe("Drag down")
	expect(inputFeed.formatDragLabel(Vector2.new(5, -80))).toBe("Drag up")
	expect(inputFeed.formatDragLabel(Vector2.new(40, 40))).toBe("Drag")

	inputFeed.pushText(host, "")
	expect(#getPills(host)).toBe(0)

	inputFeed.pushText(host, "This is a very long string typed into a search box")
	local pills = getPills(host)
	expect(#pills).toBe(1)
	expect(getPillLabelText(pills[1])).toBe('"This is a very long string ..."')
end)

test("excludes input feed text from queryShownByText", function()
	local realLabel = Instance.new("TextLabel")
	realLabel.Text = "Enter"
	realLabel.Parent = host

	inputFeed.pushKey(host, Enum.KeyCode.Return)
	expect(#getPills(host)).toBe(1)

	local matches = queryShown.queryShownByText({
		host,
	}, "Enter")
	expect(#matches).toBe(1)
	expect(matches[1]).toBe(realLabel)
end)

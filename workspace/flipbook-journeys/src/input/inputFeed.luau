local RunService = game:GetService("RunService")

local journeyOverlay = require("@root/input/journeyOverlay")

local FEED_NAME = "InputFeed"
local MAX_VISIBLE_ITEMS = 4
local HOLD_DURATION = 1.4
local FADE_DURATION = 0.35
local COALESCE_WINDOW = 0.8
local MAX_TEXT_PREVIEW_LENGTH = 28
local MAX_STEP_DT = 0.05

local FEED_MARGIN_X = 14
local FEED_MARGIN_Y = 14
local PILL_GAP = 6

local PILL_BACKGROUND = Color3.fromRGB(22, 24, 30)
local PILL_BACKGROUND_TRANSPARENCY = 0.14
local PILL_STROKE_TRANSPARENCY = 0.25

local MOUSE_ACCENT = Color3.fromRGB(167, 139, 250)
local MOUSE_STROKE = Color3.fromRGB(124, 96, 214)

local KEY_SURFACE = Color3.fromRGB(42, 46, 58)
local KEY_STROKE = Color3.fromRGB(112, 120, 144)

local TEXT_ACCENT = Color3.fromRGB(96, 165, 250)
local TEXT_BADGE_SURFACE = Color3.fromRGB(30, 52, 82)
local TEXT_STROKE = Color3.fromRGB(74, 124, 196)

local PRIMARY_TEXT = Color3.fromRGB(244, 246, 252)
local MUTED_TEXT = Color3.fromRGB(180, 188, 206)

local InputCategory = table.freeze({
	Mouse = "mouse" :: "mouse",
	Key = "key" :: "key",
	Text = "text" :: "text",
})

export type InputCategory = typeof(InputCategory.Mouse) | typeof(InputCategory.Key) | typeof(InputCategory.Text)

export type PushOptions = {
	isFastForward: boolean?,
}

type FeedItem = {
	frame: Frame,
	stroke: UIStroke,
	badgeFrame: Frame?,
	badgeStroke: UIStroke?,
	badgeBaseTransparency: number,
	badgeStrokeBaseTransparency: number,
	labels: { TextLabel },
	countLabel: TextLabel,
	coalesceKey: string?,
	count: number,
	age: number,
}

type FeedState = {
	widget: GuiBase2d,
	overlay: Frame,
	container: Frame,
	items: { FeedItem },
	nextLayoutOrder: number,
	heartbeatConnection: RBXScriptConnection?,
}

local KEY_LABELS: { [Enum.KeyCode]: string } = {
	[Enum.KeyCode.Return] = "Enter",
	[Enum.KeyCode.KeypadEnter] = "Enter",
	[Enum.KeyCode.Escape] = "Esc",
	[Enum.KeyCode.Backspace] = "Backspace",
	[Enum.KeyCode.Delete] = "Del",
	[Enum.KeyCode.Space] = "Space",
	[Enum.KeyCode.Tab] = "Tab",
	[Enum.KeyCode.Up] = "Up",
	[Enum.KeyCode.Down] = "Down",
	[Enum.KeyCode.Left] = "Left",
	[Enum.KeyCode.Right] = "Right",
	[Enum.KeyCode.LeftControl] = "Ctrl",
	[Enum.KeyCode.RightControl] = "Ctrl",
	[Enum.KeyCode.LeftShift] = "Shift",
	[Enum.KeyCode.RightShift] = "Shift",
	[Enum.KeyCode.LeftAlt] = "Alt",
	[Enum.KeyCode.RightAlt] = "Alt",
	[Enum.KeyCode.LeftSuper] = "Cmd",
	[Enum.KeyCode.RightSuper] = "Cmd",
	[Enum.KeyCode.Zero] = "0",
	[Enum.KeyCode.One] = "1",
	[Enum.KeyCode.Two] = "2",
	[Enum.KeyCode.Three] = "3",
	[Enum.KeyCode.Four] = "4",
	[Enum.KeyCode.Five] = "5",
	[Enum.KeyCode.Six] = "6",
	[Enum.KeyCode.Seven] = "7",
	[Enum.KeyCode.Eight] = "8",
	[Enum.KeyCode.Nine] = "9",
}

local feedsByWidget: { [GuiBase2d]: FeedState } = {}

local function formatKeyCode(keyCode: Enum.KeyCode): string
	return KEY_LABELS[keyCode] or keyCode.Name
end

local function formatDragLabel(delta: Vector2): string
	local absX = math.abs(delta.X)
	local absY = math.abs(delta.Y)
	if absX < 1 and absY < 1 then
		return "Drag"
	end
	if absX > absY * 1.25 then
		return if delta.X > 0 then "Drag right" else "Drag left"
	elseif absY > absX * 1.25 then
		return if delta.Y > 0 then "Drag down" else "Drag up"
	end
	return "Drag"
end

local function formatTypedPreview(text: string): string
	local clean = text:gsub("[\r\n\t]+", " ")
	local length = utf8.len(clean)
	if length and length > MAX_TEXT_PREVIEW_LENGTH then
		local cutoff = utf8.offset(clean, MAX_TEXT_PREVIEW_LENGTH)
		if cutoff then
			clean = `{clean:sub(1, cutoff - 1)}...`
		end
	elseif length == nil and #clean > MAX_TEXT_PREVIEW_LENGTH then
		clean = `{clean:sub(1, MAX_TEXT_PREVIEW_LENGTH - 1)}...`
	end
	return `"{clean}"`
end

local function applyItemOpacity(item: FeedItem, opacity: number)
	local fade = 1 - math.clamp(opacity, 0, 1)
	item.frame.BackgroundTransparency = PILL_BACKGROUND_TRANSPARENCY + (1 - PILL_BACKGROUND_TRANSPARENCY) * fade
	item.stroke.Transparency = PILL_STROKE_TRANSPARENCY + (1 - PILL_STROKE_TRANSPARENCY) * fade

	if item.badgeFrame then
		item.badgeFrame.BackgroundTransparency = item.badgeBaseTransparency + (1 - item.badgeBaseTransparency) * fade
	end
	if item.badgeStroke then
		item.badgeStroke.Transparency = item.badgeStrokeBaseTransparency + (1 - item.badgeStrokeBaseTransparency) * fade
	end

	for _, label in item.labels do
		label.TextTransparency = fade
	end
	item.countLabel.TextTransparency = fade
end

local function stopHeartbeat(state: FeedState)
	if state.heartbeatConnection then
		state.heartbeatConnection:Disconnect()
		state.heartbeatConnection = nil
	end
end

local function destroyFeedState(widget: GuiBase2d)
	local state = feedsByWidget[widget]
	if state == nil then
		return
	end
	feedsByWidget[widget] = nil
	stopHeartbeat(state)
	for _, item in state.items do
		item.frame:Destroy()
	end
	table.clear(state.items)
	state.container:Destroy()
end

journeyOverlay.registerResetHandler(destroyFeedState)

local function stepState(state: FeedState, rawDt: number)
	local dt = math.min(rawDt, MAX_STEP_DT)
	local totalLifetime = HOLD_DURATION + FADE_DURATION

	local index = 1
	while index <= #state.items do
		local item = state.items[index]
		item.age += dt
		if item.age >= totalLifetime then
			item.frame:Destroy()
			table.remove(state.items, index)
		else
			if item.age > HOLD_DURATION then
				local fadeT = math.clamp((item.age - HOLD_DURATION) / FADE_DURATION, 0, 1)
				local opacity = (1 - fadeT) ^ 2
				applyItemOpacity(item, opacity)
			else
				applyItemOpacity(item, 1)
			end
			index += 1
		end
	end

	if #state.items == 0 then
		stopHeartbeat(state)
	end
end

local function ensureHeartbeat(state: FeedState)
	if state.heartbeatConnection then
		return
	end
	state.heartbeatConnection = RunService.Heartbeat:Connect(function(dt: number)
		if not state.container:IsDescendantOf(game) and state.container.Parent == nil then
			stopHeartbeat(state)
			return
		end
		stepState(state, dt)
	end)
end

local function getOrCreateState(widget: GuiBase2d): FeedState
	local overlay = journeyOverlay.getOrCreateOverlay(widget)
	local existing = feedsByWidget[widget]
	if existing and existing.overlay == overlay and existing.container.Parent == overlay then
		return existing
	end
	if existing then
		destroyFeedState(widget)
	end

	local container = Instance.new("Frame")
	container.Name = FEED_NAME
	container.AnchorPoint = Vector2.new(0, 1)
	container.Position = UDim2.new(0, FEED_MARGIN_X, 1, -FEED_MARGIN_Y)
	container.Size = UDim2.fromOffset(0, 0)
	container.AutomaticSize = Enum.AutomaticSize.XY
	container.BackgroundTransparency = 1
	container.BorderSizePixel = 0
	container.Active = false
	container.Interactable = false
	container.Selectable = false
	container.ZIndex = 6
	container.Parent = overlay

	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	listLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, PILL_GAP)
	listLayout.Parent = container

	local state: FeedState = {
		widget = widget,
		overlay = overlay,
		container = container,
		items = {},
		nextLayoutOrder = 1,
		heartbeatConnection = nil,
	}

	feedsByWidget[widget] = state
	return state
end

local function createTextLabel(
	name: string,
	text: string,
	font: Enum.Font,
	textSize: number,
	color: Color3,
	layoutOrder: number,
	parent: Instance
): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.LayoutOrder = layoutOrder
	label.Size = UDim2.fromOffset(0, 0)
	label.AutomaticSize = Enum.AutomaticSize.XY
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Font = font
	label.TextSize = textSize
	label.TextColor3 = color
	label.Text = text
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Active = false
	label.Interactable = false
	label.Selectable = false
	label.Parent = parent
	return label
end

local function pushItem(
	widget: GuiBase2d,
	category: InputCategory,
	primaryText: string,
	coalesceKey: string?,
	options: PushOptions?
)
	if options and options.isFastForward then
		return
	end

	local state = getOrCreateState(widget)

	if coalesceKey ~= nil and #state.items > 0 then
		local latest = state.items[#state.items]
		if latest.coalesceKey == coalesceKey and latest.age <= COALESCE_WINDOW then
			latest.count += 1
			latest.age = 0
			latest.countLabel.Text = `x{latest.count}`
			latest.countLabel.Visible = true
			applyItemOpacity(latest, 1)
			ensureHeartbeat(state)
			return
		end
	end

	while #state.items >= MAX_VISIBLE_ITEMS do
		local oldest = table.remove(state.items, 1)
		if oldest then
			oldest.frame:Destroy()
		end
	end

	local pill = Instance.new("Frame")
	pill.Name = "InputPill"
	pill.LayoutOrder = state.nextLayoutOrder
	state.nextLayoutOrder += 1
	pill.Size = UDim2.fromOffset(0, 0)
	pill.AutomaticSize = Enum.AutomaticSize.XY
	pill.BackgroundColor3 = PILL_BACKGROUND
	pill.BackgroundTransparency = PILL_BACKGROUND_TRANSPARENCY
	pill.BorderSizePixel = 0
	pill.Active = false
	pill.Interactable = false
	pill.Selectable = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = pill

	local strokeColor = if category == InputCategory.Mouse
		then MOUSE_STROKE
		elseif category == InputCategory.Text then TEXT_STROKE
		else KEY_STROKE

	local stroke = Instance.new("UIStroke")
	stroke.Color = strokeColor
	stroke.Thickness = 1
	stroke.Transparency = PILL_STROKE_TRANSPARENCY
	stroke.Parent = pill

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 5)
	padding.PaddingBottom = UDim.new(0, 5)
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = pill

	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 7)
	rowLayout.Parent = pill

	local labels: { TextLabel } = {}
	local badgeFrame: Frame? = nil
	local badgeStroke: UIStroke? = nil
	local badgeBaseTransparency = 0
	local badgeStrokeBaseTransparency = 0

	if category == InputCategory.Mouse then
		local dot = Instance.new("Frame")
		dot.Name = "MouseAccent"
		dot.LayoutOrder = 1
		dot.Size = UDim2.fromOffset(8, 8)
		dot.BackgroundColor3 = MOUSE_ACCENT
		dot.BackgroundTransparency = 0
		dot.BorderSizePixel = 0
		dot.Active = false
		dot.Interactable = false
		dot.Selectable = false
		dot.Parent = pill

		local dotCorner = Instance.new("UICorner")
		dotCorner.CornerRadius = UDim.new(1, 0)
		dotCorner.Parent = dot

		badgeFrame = dot
		badgeBaseTransparency = 0

		local label = createTextLabel("InputLabel", primaryText, Enum.Font.BuilderSansBold, 13, PRIMARY_TEXT, 2, pill)
		table.insert(labels, label)
	elseif category == InputCategory.Key then
		local keycap = Instance.new("Frame")
		keycap.Name = "Keycap"
		keycap.LayoutOrder = 1
		keycap.Size = UDim2.fromOffset(0, 0)
		keycap.AutomaticSize = Enum.AutomaticSize.XY
		keycap.BackgroundColor3 = KEY_SURFACE
		keycap.BackgroundTransparency = 0
		keycap.BorderSizePixel = 0
		keycap.Active = false
		keycap.Interactable = false
		keycap.Selectable = false
		keycap.Parent = pill

		local keycapCorner = Instance.new("UICorner")
		keycapCorner.CornerRadius = UDim.new(0, 5)
		keycapCorner.Parent = keycap

		local keycapStroke = Instance.new("UIStroke")
		keycapStroke.Color = KEY_STROKE
		keycapStroke.Thickness = 1
		keycapStroke.Transparency = 0.2
		keycapStroke.Parent = keycap

		local keycapPadding = Instance.new("UIPadding")
		keycapPadding.PaddingTop = UDim.new(0, 2)
		keycapPadding.PaddingBottom = UDim.new(0, 2)
		keycapPadding.PaddingLeft = UDim.new(0, 7)
		keycapPadding.PaddingRight = UDim.new(0, 7)
		keycapPadding.Parent = keycap

		badgeFrame = keycap
		badgeStroke = keycapStroke
		badgeBaseTransparency = 0
		badgeStrokeBaseTransparency = 0.2

		local keyLabel =
			createTextLabel("InputLabel", primaryText, Enum.Font.BuilderSansBold, 13, PRIMARY_TEXT, 1, keycap)
		table.insert(labels, keyLabel)
	else
		local badge = Instance.new("Frame")
		badge.Name = "TypeBadge"
		badge.LayoutOrder = 1
		badge.Size = UDim2.fromOffset(0, 0)
		badge.AutomaticSize = Enum.AutomaticSize.XY
		badge.BackgroundColor3 = TEXT_BADGE_SURFACE
		badge.BackgroundTransparency = 0
		badge.BorderSizePixel = 0
		badge.Active = false
		badge.Interactable = false
		badge.Selectable = false
		badge.Parent = pill

		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(0, 5)
		badgeCorner.Parent = badge

		local badgePadding = Instance.new("UIPadding")
		badgePadding.PaddingTop = UDim.new(0, 2)
		badgePadding.PaddingBottom = UDim.new(0, 2)
		badgePadding.PaddingLeft = UDim.new(0, 6)
		badgePadding.PaddingRight = UDim.new(0, 6)
		badgePadding.Parent = badge

		badgeFrame = badge
		badgeBaseTransparency = 0

		local badgeLabel = createTextLabel("BadgeText", "Type", Enum.Font.BuilderSansBold, 11, TEXT_ACCENT, 1, badge)
		table.insert(labels, badgeLabel)

		local valueLabel =
			createTextLabel("InputLabel", primaryText, Enum.Font.BuilderSansMedium, 13, PRIMARY_TEXT, 2, pill)
		table.insert(labels, valueLabel)
	end

	local countLabel = createTextLabel("RepeatCount", "", Enum.Font.BuilderSansBold, 12, MUTED_TEXT, 3, pill)
	countLabel.Visible = false

	pill.Parent = state.container

	local item: FeedItem = {
		frame = pill,
		stroke = stroke,
		badgeFrame = badgeFrame,
		badgeStroke = badgeStroke,
		badgeBaseTransparency = badgeBaseTransparency,
		badgeStrokeBaseTransparency = badgeStrokeBaseTransparency,
		labels = labels,
		countLabel = countLabel,
		coalesceKey = coalesceKey,
		count = 1,
		age = 0,
	}

	table.insert(state.items, item)
	applyItemOpacity(item, 1)
	ensureHeartbeat(state)
end

local function pushClick(widget: GuiBase2d, options: PushOptions?)
	pushItem(widget, InputCategory.Mouse, "Click", nil, options)
end

local function pushDrag(widget: GuiBase2d, delta: Vector2, options: PushOptions?)
	pushItem(widget, InputCategory.Mouse, formatDragLabel(delta), nil, options)
end

local function pushKey(widget: GuiBase2d, keyCode: Enum.KeyCode, options: PushOptions?)
	local label = formatKeyCode(keyCode)
	pushItem(widget, InputCategory.Key, label, `key:{label}`, options)
end

local function pushText(widget: GuiBase2d, text: string, options: PushOptions?)
	if text == "" then
		return
	end
	pushItem(widget, InputCategory.Text, formatTypedPreview(text), nil, options)
end

local function reset(widget: GuiBase2d)
	destroyFeedState(widget)
end

local function stepForTest(widget: GuiBase2d, dt: number)
	local state = feedsByWidget[widget]
	if state then
		stepState(state, dt)
	end
end

return {
	FEED_NAME = FEED_NAME,
	MAX_VISIBLE_ITEMS = MAX_VISIBLE_ITEMS,
	formatDragLabel = formatDragLabel,
	formatKeyCode = formatKeyCode,
	pushClick = pushClick,
	pushDrag = pushDrag,
	pushKey = pushKey,
	pushText = pushText,
	reset = reset,
	stepForTest = stepForTest,
}

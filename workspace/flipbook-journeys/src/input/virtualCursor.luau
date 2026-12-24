local RunService = game:GetService("RunService")

local journeyOverlay = require("@root/input/journeyOverlay")

local OVERLAY_NAME = journeyOverlay.OVERLAY_NAME

local SPRING_STIFFNESS = 850
local SPRING_DAMPING = 2 * math.sqrt(SPRING_STIFFNESS)
local MAX_STEP_DT = 0.05

local MIN_GLIDE_DURATION = 0.14
local MAX_GLIDE_DURATION = 0.55
local GLIDE_PIXELS_PER_SECOND = 1100
local MIN_EFFECTIVE_GLIDE_DURATION = 0.06

local HALO_RESTING_SIZE = 34
local HALO_PRESSED_SIZE = 26
local ARROW_RESTING_SCALE = 1
local ARROW_PRESSED_SCALE = 0.88

local RIPPLE_START_SIZE = 14
local RIPPLE_END_SIZE = 48
local RIPPLE_DURATION = 0.38

local GLIDE_TRAIL_SPACING = 14
local GLIDE_TRAIL_START_SIZE = 7
local GLIDE_TRAIL_END_SIZE = 2
local GLIDE_TRAIL_DURATION = 0.28
local GLIDE_TRAIL_START_TRANSPARENCY = 0.5

local DRAG_TRAIL_SPACING = 10
local DRAG_TRAIL_START_SIZE = 9
local DRAG_TRAIL_END_SIZE = 3
local DRAG_TRAIL_DURATION = 0.42
local DRAG_TRAIL_START_TRANSPARENCY = 0.25

local HIGHLIGHT_PADDING = 3
local HIGHLIGHT_DURATION = 0.55

local IDLE_FADE_DELAY = 2.0
local IDLE_FADE_DURATION = 0.35

local RESTING_FILL = Color3.fromRGB(250, 250, 255)
local RESTING_OUTLINE = Color3.fromRGB(18, 20, 26)
local PRESSED_FILL = Color3.fromRGB(139, 92, 246)
local PRESSED_OUTLINE = Color3.fromRGB(255, 255, 255)
local EFFECT_COLOR = Color3.fromRGB(167, 139, 250)
local GLIDE_TRAIL_COLOR = Color3.fromRGB(196, 181, 253)

-- Pure-Frame segments forming a classic pointer arrow with its hotspot tip at (0, 0).
-- Avoids image assets and rotated ClipsDescendants so the cursor renders identically
-- in Roblox Studio and in the emulated runtime.
type ArrowSegment = {
	x: number,
	y: number,
	width: number,
	height: number,
	rotation: number,
	cornerRadius: number,
}

local ARROW_OUTLINE_EXPANSION = 4

local ARROW_SEGMENTS: { ArrowSegment } = {
	-- Left vertical spine from tip down.
	{
		x = 2,
		y = 10,
		width = 4,
		height = 16,
		rotation = 0,
		cornerRadius = 2,
	},
	-- Upper-right diagonal edge from tip down-right.
	{
		x = 8,
		y = 8,
		width = 4,
		height = 17,
		rotation = -45,
		cornerRadius = 2,
	},
	-- Lower edge connecting the left spine to the right wing.
	{
		x = 7.5,
		y = 14.5,
		width = 11,
		height = 4,
		rotation = -14,
		cornerRadius = 2,
	},
	-- Interior fill blocks bridging the gap inside the arrowhead.
	{
		x = 4.75,
		y = 11,
		width = 5.5,
		height = 7,
		rotation = 0,
		cornerRadius = 1,
	},
	{
		x = 3.75,
		y = 6.75,
		width = 3.5,
		height = 3.5,
		rotation = 0,
		cornerRadius = 1,
	},
	-- Tail stem extending down-right from the base.
	{
		x = 8.5,
		y = 17.5,
		width = 3.5,
		height = 9,
		rotation = -26,
		cornerRadius = 2,
	},
}

type RippleEffect = {
	frame: Frame,
	stroke: UIStroke,
	age: number,
}

type TrailDot = {
	frame: Frame,
	age: number,
	duration: number,
	startSize: number,
	endSize: number,
	startTransparency: number,
}

type TargetHighlight = {
	frame: Frame,
	stroke: UIStroke,
	age: number,
}

type CursorState = {
	widget: GuiBase2d,
	overlay: Frame,
	pointer: Frame,
	halo: Frame,
	haloStroke: UIStroke,
	arrowScale: UIScale,
	outlineParts: { Frame },
	fillParts: { Frame },
	position: Vector2,
	velocity: Vector2,
	target: Vector2,
	currentHaloSize: number,
	currentArrowScale: number,
	opacity: number,
	isInitialized: boolean,
	isPressed: boolean,
	isGliding: boolean,
	lastActivityAt: number,
	lastTrailPos: Vector2?,
	ripples: { RippleEffect },
	trails: { TrailDot },
	highlights: { TargetHighlight },
	heartbeatConnection: RBXScriptConnection?,
}

local cursorsByWidget: { [GuiBase2d]: CursorState } = {}

local function createArrowSegmentFrame(
	segment: ArrowSegment,
	expansion: number,
	zIndex: number,
	color: Color3,
	parent: Instance
): Frame
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset(segment.x, segment.y)
	frame.Size = UDim2.fromOffset(segment.width + expansion, segment.height + expansion)
	frame.Rotation = segment.rotation
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Interactable = false
	frame.Selectable = false
	frame.ZIndex = zIndex

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, segment.cornerRadius + math.floor(expansion / 2))
	corner.Parent = frame

	frame.Parent = parent
	return frame
end

local function applyPointerVisuals(state: CursorState)
	state.pointer.Position = UDim2.fromOffset(math.round(state.position.X), math.round(state.position.Y))

	local haloSize = math.round(state.currentHaloSize)
	state.halo.Size = UDim2.fromOffset(haloSize, haloSize)
	state.arrowScale.Scale = state.currentArrowScale

	local fillColor = if state.isPressed then PRESSED_FILL else RESTING_FILL
	local outlineColor = if state.isPressed then PRESSED_OUTLINE else RESTING_OUTLINE
	local hiddenTransparency = 1 - state.opacity

	for _, part in state.outlineParts do
		part.BackgroundColor3 = outlineColor
		part.BackgroundTransparency = math.clamp(hiddenTransparency, 0, 1)
	end
	for _, part in state.fillParts do
		part.BackgroundColor3 = fillColor
		part.BackgroundTransparency = math.clamp(hiddenTransparency, 0, 1)
	end

	local haloFillBase = if state.isPressed then 0.76 else 0.88
	local haloStrokeBase = if state.isPressed then 0.15 else 0.45
	state.halo.BackgroundTransparency = math.clamp(haloFillBase + (1 - haloFillBase) * hiddenTransparency, 0, 1)
	state.haloStroke.Transparency = math.clamp(haloStrokeBase + (1 - haloStrokeBase) * hiddenTransparency, 0, 1)
end

local function clearEffects(state: CursorState)
	for _, ripple in state.ripples do
		ripple.frame:Destroy()
	end
	table.clear(state.ripples)

	for _, dot in state.trails do
		dot.frame:Destroy()
	end
	table.clear(state.trails)

	for _, highlight in state.highlights do
		highlight.frame:Destroy()
	end
	table.clear(state.highlights)

	state.lastTrailPos = nil
end

local function spawnRipple(state: CursorState, position: Vector2)
	local frame = Instance.new("Frame")
	frame.Name = "ClickRipple"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset(math.round(position.X), math.round(position.Y))
	frame.Size = UDim2.fromOffset(RIPPLE_START_SIZE, RIPPLE_START_SIZE)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Interactable = false
	frame.Selectable = false
	frame.ZIndex = 1

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = EFFECT_COLOR
	stroke.Thickness = 2
	stroke.Transparency = 0.1
	stroke.Parent = frame

	frame.Parent = state.overlay
	table.insert(state.ripples, {
		frame = frame,
		stroke = stroke,
		age = 0,
	})
end

local function spawnTrailDot(state: CursorState, position: Vector2, isDrag: boolean)
	local startSize = if isDrag then DRAG_TRAIL_START_SIZE else GLIDE_TRAIL_START_SIZE
	local endSize = if isDrag then DRAG_TRAIL_END_SIZE else GLIDE_TRAIL_END_SIZE
	local duration = if isDrag then DRAG_TRAIL_DURATION else GLIDE_TRAIL_DURATION
	local startTransparency = if isDrag then DRAG_TRAIL_START_TRANSPARENCY else GLIDE_TRAIL_START_TRANSPARENCY

	local frame = Instance.new("Frame")
	frame.Name = if isDrag then "DragTrail" else "GlideTrail"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset(math.round(position.X), math.round(position.Y))
	frame.Size = UDim2.fromOffset(startSize, startSize)
	frame.BackgroundColor3 = if isDrag then EFFECT_COLOR else GLIDE_TRAIL_COLOR
	frame.BackgroundTransparency = startTransparency
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Interactable = false
	frame.Selectable = false
	frame.ZIndex = 1

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = frame

	frame.Parent = state.overlay
	table.insert(state.trails, {
		frame = frame,
		age = 0,
		duration = duration,
		startSize = startSize,
		endSize = endSize,
		startTransparency = startTransparency,
	})
end

local function emitTrailIfMoved(state: CursorState)
	local spacing = if state.isPressed then DRAG_TRAIL_SPACING else GLIDE_TRAIL_SPACING
	local lastTrail = state.lastTrailPos
	if lastTrail == nil then
		state.lastTrailPos = state.position
		return
	end
	if (state.position - lastTrail).Magnitude >= spacing then
		spawnTrailDot(state, state.position, state.isPressed)
		state.lastTrailPos = state.position
	end
end

local function stopHeartbeat(state: CursorState)
	if state.heartbeatConnection then
		state.heartbeatConnection:Disconnect()
		state.heartbeatConnection = nil
	end
end

local function stepState(state: CursorState, rawDt: number)
	local dt = math.min(rawDt, MAX_STEP_DT)

	-- While `glideToAsync` drives eased interpolation directly, skip the spring
	-- so the two motion curves do not fight each other.
	if not state.isGliding then
		-- Sub-step the critically-damped spring so hitches never destabilize it.
		local subSteps = if dt > 0.025 then 2 else 1
		local stepDt = dt / subSteps
		for _ = 1, subSteps do
			local displacement = state.position - state.target
			local acceleration = -SPRING_STIFFNESS * displacement - SPRING_DAMPING * state.velocity
			state.velocity += acceleration * stepDt
			state.position += state.velocity * stepDt
		end
	end

	local targetHaloSize = if state.isPressed then HALO_PRESSED_SIZE else HALO_RESTING_SIZE
	local targetArrowScale = if state.isPressed then ARROW_PRESSED_SCALE else ARROW_RESTING_SCALE
	local smoothAlpha = 1 - math.exp(-22 * dt)
	state.currentHaloSize += (targetHaloSize - state.currentHaloSize) * smoothAlpha
	state.currentArrowScale += (targetArrowScale - state.currentArrowScale) * smoothAlpha

	if state.isInitialized then
		emitTrailIfMoved(state)
	end

	local rippleIndex = 1
	while rippleIndex <= #state.ripples do
		local ripple = state.ripples[rippleIndex]
		ripple.age += dt
		local t = math.clamp(ripple.age / RIPPLE_DURATION, 0, 1)
		if t >= 1 then
			ripple.frame:Destroy()
			table.remove(state.ripples, rippleIndex)
		else
			local eased = 1 - (1 - t) ^ 3
			local size = math.round(RIPPLE_START_SIZE + (RIPPLE_END_SIZE - RIPPLE_START_SIZE) * eased)
			ripple.frame.Size = UDim2.fromOffset(size, size)
			ripple.stroke.Transparency = 0.1 + 0.9 * eased
			rippleIndex += 1
		end
	end

	local trailIndex = 1
	while trailIndex <= #state.trails do
		local dot = state.trails[trailIndex]
		dot.age += dt
		local t = math.clamp(dot.age / dot.duration, 0, 1)
		if t >= 1 then
			dot.frame:Destroy()
			table.remove(state.trails, trailIndex)
		else
			local size = math.round(dot.startSize + (dot.endSize - dot.startSize) * t)
			dot.frame.Size = UDim2.fromOffset(size, size)
			dot.frame.BackgroundTransparency = dot.startTransparency + (1 - dot.startTransparency) * t
			trailIndex += 1
		end
	end

	local highlightIndex = 1
	while highlightIndex <= #state.highlights do
		local highlight = state.highlights[highlightIndex]
		highlight.age += dt
		local t = math.clamp(highlight.age / HIGHLIGHT_DURATION, 0, 1)
		if t >= 1 then
			highlight.frame:Destroy()
			table.remove(state.highlights, highlightIndex)
		else
			local eased = t * t
			highlight.frame.BackgroundTransparency = 0.88 + 0.12 * eased
			highlight.stroke.Transparency = 0.1 + 0.9 * eased
			highlightIndex += 1
		end
	end

	local idleFor = os.clock() - state.lastActivityAt
	if not state.isPressed and not state.isGliding and idleFor > IDLE_FADE_DELAY then
		local fadeT = math.clamp((idleFor - IDLE_FADE_DELAY) / IDLE_FADE_DURATION, 0, 1)
		state.opacity = 1 - fadeT
		if fadeT >= 1 and #state.ripples == 0 and #state.trails == 0 and #state.highlights == 0 then
			state.pointer.Visible = false
			state.isInitialized = false
			stopHeartbeat(state)
			return
		end
	else
		state.opacity = math.min(1, state.opacity + dt * 8)
	end

	applyPointerVisuals(state)
end

local function ensureHeartbeat(state: CursorState)
	if state.heartbeatConnection then
		return
	end
	state.heartbeatConnection = RunService.Heartbeat:Connect(function(dt: number)
		if not state.overlay:IsDescendantOf(game) and state.overlay.Parent == nil then
			stopHeartbeat(state)
			return
		end
		stepState(state, dt)
	end)
end

local function destroyCursorState(widget: GuiBase2d)
	local state = cursorsByWidget[widget]
	if state == nil then
		return
	end
	cursorsByWidget[widget] = nil
	stopHeartbeat(state)
	clearEffects(state)
	state.pointer:Destroy()
end

journeyOverlay.registerResetHandler(destroyCursorState)

local function getOrCreateState(widget: GuiBase2d): CursorState
	local overlay = journeyOverlay.getOrCreateOverlay(widget)
	local existing = cursorsByWidget[widget]
	if existing and existing.overlay == overlay and existing.pointer.Parent == overlay then
		return existing
	end
	if existing then
		destroyCursorState(widget)
	end

	local pointer = Instance.new("Frame")
	pointer.Name = "Pointer"
	pointer.AnchorPoint = Vector2.new(0, 0)
	pointer.Size = UDim2.fromOffset(0, 0)
	pointer.BackgroundTransparency = 1
	pointer.BorderSizePixel = 0
	pointer.Active = false
	pointer.Interactable = false
	pointer.Selectable = false
	pointer.ZIndex = 4
	pointer.Visible = false
	pointer.Parent = overlay

	local halo = Instance.new("Frame")
	halo.Name = "Halo"
	halo.AnchorPoint = Vector2.new(0.5, 0.5)
	halo.Position = UDim2.fromOffset(0, 0)
	halo.Size = UDim2.fromOffset(HALO_RESTING_SIZE, HALO_RESTING_SIZE)
	halo.BackgroundColor3 = EFFECT_COLOR
	halo.BackgroundTransparency = 0.88
	halo.BorderSizePixel = 0
	halo.Active = false
	halo.Interactable = false
	halo.Selectable = false
	halo.ZIndex = 1
	halo.Parent = pointer

	local haloCorner = Instance.new("UICorner")
	haloCorner.CornerRadius = UDim.new(1, 0)
	haloCorner.Parent = halo

	local haloStroke = Instance.new("UIStroke")
	haloStroke.Color = EFFECT_COLOR
	haloStroke.Thickness = 2
	haloStroke.Transparency = 0.45
	haloStroke.Parent = halo

	local arrow = Instance.new("Frame")
	arrow.Name = "Arrow"
	arrow.AnchorPoint = Vector2.new(0, 0)
	arrow.Position = UDim2.fromOffset(0, 0)
	arrow.Size = UDim2.fromOffset(22, 26)
	arrow.BackgroundTransparency = 1
	arrow.BorderSizePixel = 0
	arrow.Active = false
	arrow.Interactable = false
	arrow.Selectable = false
	arrow.ZIndex = 2
	arrow.Parent = pointer

	local arrowScale = Instance.new("UIScale")
	arrowScale.Scale = ARROW_RESTING_SCALE
	arrowScale.Parent = arrow

	local outlineParts: { Frame } = {}
	local fillParts: { Frame } = {}
	for _, segment in ARROW_SEGMENTS do
		table.insert(outlineParts, createArrowSegmentFrame(segment, ARROW_OUTLINE_EXPANSION, 2, RESTING_OUTLINE, arrow))
		table.insert(fillParts, createArrowSegmentFrame(segment, 0, 3, RESTING_FILL, arrow))
	end

	local state: CursorState = {
		widget = widget,
		overlay = overlay,
		pointer = pointer,
		halo = halo,
		haloStroke = haloStroke,
		arrowScale = arrowScale,
		outlineParts = outlineParts,
		fillParts = fillParts,
		position = Vector2.zero,
		velocity = Vector2.zero,
		target = Vector2.zero,
		currentHaloSize = HALO_RESTING_SIZE,
		currentArrowScale = ARROW_RESTING_SCALE,
		opacity = 0,
		isInitialized = false,
		isPressed = false,
		isGliding = false,
		lastActivityAt = os.clock(),
		lastTrailPos = nil,
		ripples = {},
		trails = {},
		highlights = {},
		heartbeatConnection = nil,
	}

	cursorsByWidget[widget] = state
	return state
end

local function getGlideDuration(distance: number, speed: number?): number
	if distance <= 1 then
		return 0
	end
	local baseDuration =
		math.clamp(MIN_GLIDE_DURATION + distance / GLIDE_PIXELS_PER_SECOND, MIN_GLIDE_DURATION, MAX_GLIDE_DURATION)
	local factor = if speed and speed > 0 then speed else 1
	return math.max(MIN_EFFECTIVE_GLIDE_DURATION, baseDuration / factor)
end

local function moveTo(widget: GuiBase2d, position: Vector2)
	local state = getOrCreateState(widget)
	state.lastActivityAt = os.clock()
	state.target = position

	if not state.isInitialized then
		state.isInitialized = true
		state.position = position
		state.velocity = Vector2.zero
		state.lastTrailPos = position
		state.opacity = 1
	end

	state.pointer.Visible = true
	applyPointerVisuals(state)
	ensureHeartbeat(state)
end

export type GlideOptions = {
	speed: number?,
	isFastForward: boolean?,
	isCancelled: (() -> boolean)?,
}

export type HighlightOptions = {
	isFastForward: boolean?,
}

local function glideToAsync(widget: GuiBase2d, position: Vector2, options: GlideOptions?)
	local isCancelled = if options then options.isCancelled else nil
	if isCancelled and isCancelled() then
		return
	end

	local state = getOrCreateState(widget)
	local wasInitialized = state.isInitialized
	local startPos = state.position

	moveTo(widget, position)

	local isFastForward = if options then options.isFastForward else false
	if isFastForward or not wasInitialized then
		state.position = position
		state.velocity = Vector2.zero
		state.lastTrailPos = position
		applyPointerVisuals(state)
		return
	end

	local distance = (position - startPos).Magnitude
	local speed = if options then options.speed else nil
	local duration = getGlideDuration(distance, speed)
	if duration <= 0 then
		state.position = position
		state.velocity = Vector2.zero
		applyPointerVisuals(state)
		return
	end

	state.isGliding = true
	state.velocity = Vector2.zero

	local elapsed = 0
	while elapsed < duration do
		local dt = RunService.Heartbeat:Wait()
		if isCancelled and isCancelled() then
			state.isGliding = false
			return
		end
		elapsed += dt
		state.lastActivityAt = os.clock()
		local t = math.clamp(elapsed / duration, 0, 1)
		local eased = t * t * (3 - 2 * t)
		state.position = startPos:Lerp(position, eased)
		state.target = position
		emitTrailIfMoved(state)
		applyPointerVisuals(state)
	end

	state.isGliding = false
	state.position = position
	state.velocity = Vector2.zero
	state.lastTrailPos = position
	applyPointerVisuals(state)
end

local function highlightTarget(widget: GuiBase2d, target: GuiObject, options: HighlightOptions?)
	if options and options.isFastForward then
		return
	end

	if target.AbsoluteSize.X <= 0 or target.AbsoluteSize.Y <= 0 then
		return
	end

	local state = getOrCreateState(widget)
	state.lastActivityAt = os.clock()

	local relPos = target.AbsolutePosition - widget.AbsolutePosition
	local frame = Instance.new("Frame")
	frame.Name = "TargetHighlight"
	frame.AnchorPoint = Vector2.new(0, 0)
	frame.Position =
		UDim2.fromOffset(math.round(relPos.X - HIGHLIGHT_PADDING), math.round(relPos.Y - HIGHLIGHT_PADDING))
	frame.Size = UDim2.fromOffset(
		math.round(target.AbsoluteSize.X + HIGHLIGHT_PADDING * 2),
		math.round(target.AbsoluteSize.Y + HIGHLIGHT_PADDING * 2)
	)
	frame.BackgroundColor3 = EFFECT_COLOR
	frame.BackgroundTransparency = 0.88
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Interactable = false
	frame.Selectable = false
	frame.ZIndex = 1

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = EFFECT_COLOR
	stroke.Thickness = 2
	stroke.Transparency = 0.1
	stroke.Parent = frame

	frame.Parent = state.overlay
	table.insert(state.highlights, {
		frame = frame,
		stroke = stroke,
		age = 0,
	})

	ensureHeartbeat(state)
end

local function press(widget: GuiBase2d, position: Vector2)
	moveTo(widget, position)
	local state = getOrCreateState(widget)
	state.isPressed = true
	state.lastTrailPos = state.position
	spawnRipple(state, position)
	applyPointerVisuals(state)
end

local function release(widget: GuiBase2d, position: Vector2)
	moveTo(widget, position)
	local state = getOrCreateState(widget)
	state.isPressed = false
	state.lastTrailPos = state.position
	applyPointerVisuals(state)
end

local function reset(widget: GuiBase2d)
	journeyOverlay.destroyOverlay(widget)
end

local function stepForTest(widget: GuiBase2d, dt: number)
	local state = cursorsByWidget[widget]
	if state then
		stepState(state, dt)
	end
end

return {
	OVERLAY_NAME = OVERLAY_NAME,
	getGlideDuration = getGlideDuration,
	glideToAsync = glideToAsync,
	highlightTarget = highlightTarget,
	moveTo = moveTo,
	press = press,
	release = release,
	reset = reset,
	stepForTest = stepForTest,
}

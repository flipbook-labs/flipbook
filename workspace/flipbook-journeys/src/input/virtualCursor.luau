local RunService = game:GetService("RunService")

local OVERLAY_NAME = "__FlipbookVirtualCursor"
local OVERLAY_ZINDEX = 10000

local RESTING_SIZE = 16
local PRESSED_SIZE = 12
local SPRING_STIFFNESS = 850
local SPRING_DAMPING = 2 * math.sqrt(SPRING_STIFFNESS)
local MAX_STEP_DT = 0.05
local ARRIVAL_EPSILON = 4
local MAX_GLIDE_DURATION = 0.28

local RIPPLE_START_SIZE = 14
local RIPPLE_END_SIZE = 44
local RIPPLE_DURATION = 0.36

local TRAIL_SPACING = 12
local TRAIL_START_SIZE = 8
local TRAIL_END_SIZE = 2
local TRAIL_DURATION = 0.32

local IDLE_FADE_DELAY = 2.0
local IDLE_FADE_DURATION = 0.35

local RESTING_FILL = Color3.fromRGB(250, 250, 255)
local RESTING_STROKE = Color3.fromRGB(20, 22, 28)
local PRESSED_FILL = Color3.fromRGB(139, 92, 246)
local PRESSED_STROKE = Color3.fromRGB(255, 255, 255)
local EFFECT_COLOR = Color3.fromRGB(167, 139, 250)

type RippleEffect = {
	frame: Frame,
	stroke: UIStroke,
	age: number,
}

type TrailDot = {
	frame: Frame,
	age: number,
}

type CursorState = {
	widget: GuiBase2d,
	overlay: Frame,
	puck: Frame,
	puckStroke: UIStroke,
	position: Vector2,
	velocity: Vector2,
	target: Vector2,
	currentSize: number,
	opacity: number,
	isInitialized: boolean,
	isPressed: boolean,
	lastActivityAt: number,
	lastTrailPos: Vector2?,
	ripples: { RippleEffect },
	trails: { TrailDot },
	heartbeatConnection: RBXScriptConnection?,
	destroyingConnection: RBXScriptConnection?,
}

local cursorsByWidget: { [GuiBase2d]: CursorState } = {}

local function applyPuckVisuals(state: CursorState)
	local size = math.round(state.currentSize)
	state.puck.Size = UDim2.fromOffset(size, size)
	state.puck.Position = UDim2.fromOffset(math.round(state.position.X), math.round(state.position.Y))
	state.puck.BackgroundColor3 = if state.isPressed then PRESSED_FILL else RESTING_FILL
	state.puckStroke.Color = if state.isPressed then PRESSED_STROKE else RESTING_STROKE

	local hiddenTransparency = 1 - state.opacity
	state.puck.BackgroundTransparency = math.clamp(hiddenTransparency + 0.05, 0, 1)
	state.puckStroke.Transparency = math.clamp(hiddenTransparency, 0, 1)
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

local function spawnTrailDot(state: CursorState, position: Vector2)
	local frame = Instance.new("Frame")
	frame.Name = "DragTrail"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromOffset(math.round(position.X), math.round(position.Y))
	frame.Size = UDim2.fromOffset(TRAIL_START_SIZE, TRAIL_START_SIZE)
	frame.BackgroundColor3 = EFFECT_COLOR
	frame.BackgroundTransparency = 0.35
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
	})
end

local function stopHeartbeat(state: CursorState)
	if state.heartbeatConnection then
		state.heartbeatConnection:Disconnect()
		state.heartbeatConnection = nil
	end
end

local function stepState(state: CursorState, rawDt: number)
	local dt = math.min(rawDt, MAX_STEP_DT)

	-- Sub-step the critically-damped spring so hitches never destabilize it.
	local subSteps = if dt > 0.025 then 2 else 1
	local stepDt = dt / subSteps
	for _ = 1, subSteps do
		local displacement = state.position - state.target
		local acceleration = -SPRING_STIFFNESS * displacement - SPRING_DAMPING * state.velocity
		state.velocity += acceleration * stepDt
		state.position += state.velocity * stepDt
	end

	local targetSize = if state.isPressed then PRESSED_SIZE else RESTING_SIZE
	local sizeAlpha = 1 - math.exp(-22 * dt)
	state.currentSize += (targetSize - state.currentSize) * sizeAlpha

	if state.isPressed then
		local lastTrail = state.lastTrailPos
		if lastTrail == nil or (state.position - lastTrail).Magnitude >= TRAIL_SPACING then
			spawnTrailDot(state, state.position)
			state.lastTrailPos = state.position
		end
	end

	-- Advance click ripples.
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

	-- Advance drag trail dots.
	local trailIndex = 1
	while trailIndex <= #state.trails do
		local dot = state.trails[trailIndex]
		dot.age += dt
		local t = math.clamp(dot.age / TRAIL_DURATION, 0, 1)
		if t >= 1 then
			dot.frame:Destroy()
			table.remove(state.trails, trailIndex)
		else
			local size = math.round(TRAIL_START_SIZE + (TRAIL_END_SIZE - TRAIL_START_SIZE) * t)
			dot.frame.Size = UDim2.fromOffset(size, size)
			dot.frame.BackgroundTransparency = 0.35 + 0.65 * t
			trailIndex += 1
		end
	end

	-- Fade out smoothly after idle inactivity and disconnect Heartbeat once invisible.
	local idleFor = os.clock() - state.lastActivityAt
	if not state.isPressed and idleFor > IDLE_FADE_DELAY then
		local fadeT = math.clamp((idleFor - IDLE_FADE_DELAY) / IDLE_FADE_DURATION, 0, 1)
		state.opacity = 1 - fadeT
		if fadeT >= 1 and #state.ripples == 0 and #state.trails == 0 then
			state.overlay.Visible = false
			state.isInitialized = false
			stopHeartbeat(state)
			return
		end
	else
		state.opacity = math.min(1, state.opacity + dt * 8)
	end

	applyPuckVisuals(state)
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

local function destroyState(widget: GuiBase2d)
	local state = cursorsByWidget[widget]
	if state == nil then
		return
	end
	cursorsByWidget[widget] = nil
	stopHeartbeat(state)
	if state.destroyingConnection then
		state.destroyingConnection:Disconnect()
		state.destroyingConnection = nil
	end
	clearEffects(state)
	state.overlay:Destroy()
end

local function getOrCreateState(widget: GuiBase2d): CursorState
	local existing = cursorsByWidget[widget]
	if existing and existing.overlay.Parent == widget then
		return existing
	end
	if existing then
		destroyState(widget)
	end

	local overlay = Instance.new("Frame")
	overlay.Name = OVERLAY_NAME
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.ClipsDescendants = false
	overlay.Active = false
	overlay.Interactable = false
	overlay.Selectable = false
	overlay.ZIndex = OVERLAY_ZINDEX
	overlay.Visible = false
	overlay.Parent = widget

	local puck = Instance.new("Frame")
	puck.Name = "Pointer"
	puck.AnchorPoint = Vector2.new(0.5, 0.5)
	puck.Size = UDim2.fromOffset(RESTING_SIZE, RESTING_SIZE)
	puck.BackgroundColor3 = RESTING_FILL
	puck.BorderSizePixel = 0
	puck.Active = false
	puck.Interactable = false
	puck.Selectable = false
	puck.ZIndex = 2
	puck.Parent = overlay

	local puckCorner = Instance.new("UICorner")
	puckCorner.CornerRadius = UDim.new(1, 0)
	puckCorner.Parent = puck

	local puckStroke = Instance.new("UIStroke")
	puckStroke.Color = RESTING_STROKE
	puckStroke.Thickness = 2
	puckStroke.Parent = puck

	local state: CursorState = {
		widget = widget,
		overlay = overlay,
		puck = puck,
		puckStroke = puckStroke,
		position = Vector2.zero,
		velocity = Vector2.zero,
		target = Vector2.zero,
		currentSize = RESTING_SIZE,
		opacity = 0,
		isInitialized = false,
		isPressed = false,
		lastActivityAt = os.clock(),
		lastTrailPos = nil,
		ripples = {},
		trails = {},
		heartbeatConnection = nil,
		destroyingConnection = nil,
	}

	state.destroyingConnection = widget.Destroying:Connect(function()
		destroyState(widget)
	end)

	cursorsByWidget[widget] = state
	return state
end

local function moveTo(widget: GuiBase2d, position: Vector2)
	local state = getOrCreateState(widget)
	state.lastActivityAt = os.clock()
	state.target = position

	if not state.isInitialized then
		state.isInitialized = true
		state.position = position
		state.velocity = Vector2.zero
		state.opacity = 1
	end

	state.overlay.Visible = true
	applyPuckVisuals(state)
	ensureHeartbeat(state)
end

export type GlideOptions = {
	speed: number?,
	isFastForward: boolean?,
	isCancelled: (() -> boolean)?,
}

local function glideToAsync(widget: GuiBase2d, position: Vector2, options: GlideOptions?)
	local isCancelled = if options then options.isCancelled else nil
	if isCancelled and isCancelled() then
		return
	end

	moveTo(widget, position)
	local state = getOrCreateState(widget)

	local isFastForward = if options then options.isFastForward else false
	if isFastForward then
		state.position = position
		state.velocity = Vector2.zero
		applyPuckVisuals(state)
		return
	end

	local speed = if options and options.speed and options.speed > 0 then options.speed else 1
	local maxDuration = math.max(0.06, MAX_GLIDE_DURATION / speed)
	local elapsed = 0

	while (state.position - position).Magnitude > ARRIVAL_EPSILON and elapsed < maxDuration do
		elapsed += RunService.Heartbeat:Wait()
		if isCancelled and isCancelled() then
			return
		end
	end

	-- Snap any remaining sub-pixel tail so the subsequent click ripple lands
	-- directly on top of the pointer puck.
	state.position = position
	state.velocity = Vector2.zero
	applyPuckVisuals(state)
end

local function press(widget: GuiBase2d, position: Vector2)
	moveTo(widget, position)
	local state = getOrCreateState(widget)
	state.isPressed = true
	state.lastTrailPos = state.position
	spawnRipple(state, position)
	applyPuckVisuals(state)
end

local function release(widget: GuiBase2d, position: Vector2)
	moveTo(widget, position)
	local state = getOrCreateState(widget)
	state.isPressed = false
	state.lastTrailPos = nil
	applyPuckVisuals(state)
end

local function reset(widget: GuiBase2d)
	destroyState(widget)
end

local function stepForTest(widget: GuiBase2d, dt: number)
	local state = cursorsByWidget[widget]
	if state then
		stepState(state, dt)
	end
end

return {
	OVERLAY_NAME = OVERLAY_NAME,
	glideToAsync = glideToAsync,
	moveTo = moveTo,
	press = press,
	release = release,
	reset = reset,
	stepForTest = stepForTest,
}

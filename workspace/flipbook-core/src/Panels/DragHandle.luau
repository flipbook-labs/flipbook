local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Sift = require("@pkg/Sift")

local PluginStore = require("@root/Plugin/PluginStore")
local types = require("@root/Panels/types")
local useBrandAccent = require("@root/Common/useBrandAccent")

local useCallback = React.useCallback
local useEffect = React.useEffect
local useRef = React.useRef
local useSignalState = ReactCharm.useSignalState
local useState = React.useState
local useTokens = Foundation.Hooks.useTokens

local defaultProps = {
	size = 8, -- px
	hoverIconX = "rbxasset://textures/StudioUIEditor/icon_resize2.png",
	hoverIconY = "rbxasset://textures/StudioUIEditor/icon_resize4.png",
}

export type Props = {
	handle: types.DragHandle,
	size: number?,
	hoverIconX: string?,
	hoverIconY: string?,
	onDragStart: (() -> ())?,
	onDrag: (totalDelta: Vector2) -> (),
	onDragEnd: (() -> ())?,
}

type InternalProps = Props & typeof(defaultProps)

local function DragHandle(providedProps: Props)
	local props: InternalProps = Sift.Dictionary.merge(defaultProps, providedProps)
	local brandAccent = useBrandAccent()
	local tokens = useTokens()

	local pluginStore = useSignalState(PluginStore.get)
	local plugin = useSignalState(pluginStore.getPlugin)

	local isDragging, setIsDragging = useState(false)
	local isHovered, setIsHovered = useState(false)

	local dragOriginRef = useRef<<Vector2?>>(nil)
	local onDragStartRef = useRef(props.onDragStart)
	onDragStartRef.current = props.onDragStart
	local onDragRef = useRef(props.onDrag)
	onDragRef.current = props.onDrag
	local onDragEndRef = useRef(props.onDragEnd)
	onDragEndRef.current = props.onDragEnd

	local isHorizontal = props.handle == types.DragHandle.Left or props.handle == types.DragHandle.Right
	local dragAxis = if isHorizontal then Vector2.new(1, 0) else Vector2.new(0, 1)
	local cursorIcon = if isHorizontal then props.hoverIconX else props.hoverIconY
	local isActive = isHovered or isDragging

	--[[
		The UIDragDetector rendered below sets CursorIcon and ActivatedCursorIcon
		to drive the resize cursor in embedded experiences (`ScreenGui`), where
		`plugin` is a no-op stub. In a Studio plugin widget (`DockWidgetPluginGui`),
		those properties don't update the widget cursor, so this also writes
		`cursorIcon` to `plugin:GetMouse().Icon` while the handle is active.
	]]
	useEffect(function(): (() -> ())?
		if not plugin or not isActive then
			return nil
		end

		local mouse = plugin:GetMouse()
		mouse.Icon = cursorIcon

		return function()
			mouse.Icon = ""
		end
	end, { plugin, isActive, cursorIcon } :: { unknown })

	local onDragStart = useCallback(function(_rbx: UIDragDetector, inputPosition: Vector2)
		dragOriginRef.current = inputPosition
		setIsDragging(true)
		if onDragStartRef.current then
			onDragStartRef.current()
		end
	end, {})

	local onDragContinue = useCallback(function(rbx: UIDragDetector, inputPosition: Vector2)
		local origin = dragOriginRef.current
		if origin == nil then
			return
		end

		local pointerDelta = inputPosition - origin
		local projectedDelta = if pointerDelta ~= Vector2.zero
			then Vector2.new(pointerDelta.X * dragAxis.X, pointerDelta.Y * dragAxis.Y)
			else Vector2.new(rbx.DragUDim2.X.Offset, rbx.DragUDim2.Y.Offset)

		onDragRef.current(projectedDelta)
	end, { dragAxis })

	local onDragEnd = useCallback(function(rbx: UIDragDetector, _inputPosition: Vector2)
		if dragOriginRef.current == nil then
			return
		end
		dragOriginRef.current = nil
		rbx.DragUDim2 = UDim2.new()
		setIsDragging(false)
		if onDragEndRef.current then
			onDragEndRef.current()
		end
	end, {})

	local onMouseEnter = useCallback(function()
		setIsHovered(true)
	end, {})

	local onMouseLeave = useCallback(function()
		setIsHovered(false)
	end, {})

	local hitboxSize: UDim2
	local restingLineSize: UDim2
	local activeLineSize: UDim2
	local position: UDim2
	local anchorPoint: Vector2

	if isHorizontal then
		hitboxSize = UDim2.new(0, props.size, 1, 0)
		restingLineSize = UDim2.new(0, 1, 1, 0)
		activeLineSize = UDim2.new(0, 2, 1, 0)
		anchorPoint = Vector2.new(0.5, 0)
		position = if props.handle == types.DragHandle.Right then UDim2.fromScale(1, 0) else UDim2.fromScale(0, 0)
	else
		hitboxSize = UDim2.new(1, 0, 0, props.size)
		restingLineSize = UDim2.new(1, 0, 0, 1)
		activeLineSize = UDim2.new(1, 0, 0, 2)
		anchorPoint = Vector2.new(0, 0.5)
		position = if props.handle == types.DragHandle.Bottom then UDim2.fromScale(0, 1) else UDim2.fromScale(0, 0)
	end

	-- lute-lint-ignore(no_any)
	local untypedOnMouseEnter, untypedOnMouseLeave = onMouseEnter :: any, onMouseLeave :: any
	-- lute-lint-ignore(no_any)
	local untypedOnDragStart, untypedOnDragContinue, untypedOnDragEnd =
		onDragStart :: any, onDragContinue :: any, onDragEnd :: any

	return React.createElement("Frame", {
		Size = hitboxSize,
		Position = position,
		AnchorPoint = anchorPoint,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
		Selectable = false,
		ZIndex = 10,
		[React.Event.MouseEnter] = untypedOnMouseEnter,
		[React.Event.MouseLeave] = untypedOnMouseLeave,
	}, {
		DragDetector = React.createElement("UIDragDetector", {
			DragStyle = Enum.UIDragDetectorDragStyle.TranslateLine,
			DragAxis = dragAxis,
			ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset,
			CursorIcon = cursorIcon,
			ActivatedCursorIcon = cursorIcon,
			[React.Event.DragStart] = untypedOnDragStart,
			[React.Event.DragContinue] = untypedOnDragContinue,
			[React.Event.DragEnd] = untypedOnDragEnd,
		}),

		Highlight = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = if isActive then activeLineSize else restingLineSize,
			BorderSizePixel = 0,
			BackgroundColor3 = if isActive then brandAccent.Color3 else tokens.Color.Stroke.Default.Color3,
			BackgroundTransparency = if isActive
				then brandAccent.Transparency
				else tokens.Color.Stroke.Default.Transparency,
		}),
	})
end

return DragHandle

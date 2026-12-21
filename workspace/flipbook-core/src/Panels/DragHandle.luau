local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local ReactRoblox = require("@pkg/ReactRoblox")
local Sift = require("@pkg/Sift")

local PluginStore = require("@root/Plugin/PluginStore")
local types = require("@root/Panels/types")
local useBrandAccent = require("@root/Common/useBrandAccent")

local useCallback = React.useCallback
local useEffect = React.useEffect
local useOverlay = Foundation.Hooks.useOverlay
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
	local overlayGui = useOverlay()

	local pluginStore = useSignalState(PluginStore.get)
	local plugin = useSignalState(pluginStore.getPlugin)

	local isDragging, setIsDragging = useState(false)
	local isHovered, setIsHovered = useState(false)
	local dragOriginRef = useRef<<Vector2?>>(nil)

	local isHorizontal = props.handle == types.DragHandle.Left or props.handle == types.DragHandle.Right

	local endDrag = useCallback(function()
		if dragOriginRef.current == nil then
			return
		end
		dragOriginRef.current = nil
		setIsDragging(false)
		if props.onDragEnd then
			props.onDragEnd()
		end
	end, { props.onDragEnd } :: { unknown })

	local onInputBegan = useCallback(function(_rbx: GuiObject, input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragOriginRef.current = Vector2.new(input.Position.X, input.Position.Y)
			setIsDragging(true)
			if props.onDragStart then
				props.onDragStart()
			end
		end
	end, { props.onDragStart } :: { unknown })

	local onPointerMoved = useCallback(function(_rbx: GuiObject, input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local origin = dragOriginRef.current
		if origin == nil then
			return
		end
		local current = Vector2.new(input.Position.X, input.Position.Y)
		props.onDrag(current - origin)
	end, { props.onDrag } :: { unknown })

	local onPointerEnded = useCallback(function(_rbx: GuiObject, input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			endDrag()
		end
	end, { endDrag } :: { unknown })

	local onMouseEnter = useCallback(function()
		setIsHovered(true)
	end, {})

	local onMouseLeave = useCallback(function()
		setIsHovered(false)
	end, {})

	useEffect(
		function(): (() -> ())?
			if not plugin then
				return nil
			end

			local mouse = plugin:GetMouse()
			if isHovered or isDragging then
				mouse.Icon = if isHorizontal then props.hoverIconX else props.hoverIconY
			else
				mouse.Icon = ""
			end

			return function()
				if isHovered or isDragging then
					mouse.Icon = ""
				end
			end
		end,
		{
			plugin,
			isDragging,
			isHovered,
			isHorizontal,
			props.hoverIconX,
			props.hoverIconY,
		} :: { unknown }
	)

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

	local isActive = isHovered or isDragging

	--[[
		Inside a Studio DockWidgetPluginGui, UserInputService does not receive
		widget mouse events and the thin 8px handle loses events as soon as the
		pointer moves past it. While dragging, capture pointer movement and
		button release across the entire overlay so resizing tracks 1:1.
	]]
	local dragOverlay: React.Node = nil
	if isDragging and overlayGui then
		dragOverlay = ReactRoblox.createPortal({
			ResizeCaptureOverlay = React.createElement("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
				Active = true,
				ZIndex = 10000,
				[React.Event.InputChanged] = onPointerMoved,
				[React.Event.InputEnded] = onPointerEnded,
			}),
		}, overlayGui)
	end

	local onHandlePointerMoved = useCallback(function(rbx: GuiObject, input: InputObject)
		if overlayGui == nil then
			onPointerMoved(rbx, input)
		end
	end, { overlayGui, onPointerMoved } :: { unknown })

	local onHandlePointerEnded = useCallback(function(rbx: GuiObject, input: InputObject)
		if overlayGui == nil then
			onPointerEnded(rbx, input)
		end
	end, { overlayGui, onPointerEnded } :: { unknown })

	-- lute-lint-ignore(no_any)
	local untypedOnMouseEnter, untypedOnMouseLeave = onMouseEnter :: any, onMouseLeave :: any

	return React.createElement(React.Fragment, nil, {
		Handle = React.createElement("TextButton", {
			Size = hitboxSize,
			Position = position,
			AnchorPoint = anchorPoint,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 10,
			[React.Event.InputBegan] = onInputBegan,
			[React.Event.InputChanged] = onHandlePointerMoved,
			[React.Event.InputEnded] = onHandlePointerEnded,
			[React.Event.MouseEnter] = untypedOnMouseEnter,
			[React.Event.MouseLeave] = untypedOnMouseLeave,
		}, {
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
		}),

		DragOverlay = dragOverlay,
	})
end

return DragHandle

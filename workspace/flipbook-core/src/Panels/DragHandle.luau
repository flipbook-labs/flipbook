local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

local function isInputFinished(input: InputObject): boolean
	return input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel
end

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
	local lastReportedPosRef = useRef<<Vector2?>>(nil)
	local activeDragInputRef = useRef<<InputObject?>>(nil)
	local hostWidgetRef = useRef<<DockWidgetPluginGui?>>(nil)
	local stateConnRef = useRef<<RBXScriptConnection?>>(nil)
	local onDragRef = useRef(props.onDrag)
	onDragRef.current = props.onDrag
	local onDragEndRef = useRef(props.onDragEnd)
	onDragEndRef.current = props.onDragEnd

	local isHorizontal = props.handle == types.DragHandle.Left or props.handle == types.DragHandle.Right

	local endDrag = useCallback(function()
		if stateConnRef.current then
			stateConnRef.current:Disconnect()
			stateConnRef.current = nil
		end
		activeDragInputRef.current = nil
		hostWidgetRef.current = nil
		lastReportedPosRef.current = nil
		if dragOriginRef.current == nil then
			return
		end
		dragOriginRef.current = nil
		setIsDragging(false)
		if onDragEndRef.current then
			onDragEndRef.current()
		end
	end, {})

	useEffect(function()
		return function()
			if stateConnRef.current then
				stateConnRef.current:Disconnect()
				stateConnRef.current = nil
			end
		end
	end, {})

	--[[
		Drive pointer tracking from DockWidgetPluginGui:GetRelativeMousePosition()
		on every Heartbeat while dragging. That reads the exact cursor position
		1:1 even on the first frame before the overlay mounts, during fast moves,
		or when dragging past the edge of the widget to snap-close a panel.
	]]
	useEffect(function(): (() -> ())?
		if not isDragging then
			return nil
		end

		local dragInput = activeDragInputRef.current
		if dragInput and isInputFinished(dragInput) then
			endDrag()
			return nil
		end

		local heartbeatConn = RunService.Heartbeat:Connect(function()
			local origin = dragOriginRef.current
			if origin == nil then
				return
			end

			local activeInput = activeDragInputRef.current
			if activeInput and isInputFinished(activeInput) then
				endDrag()
				return
			end

			local hostWidget = hostWidgetRef.current
			if hostWidget then
				local currentPos = hostWidget:GetRelativeMousePosition()
				if lastReportedPosRef.current ~= currentPos then
					lastReportedPosRef.current = currentPos
					onDragRef.current(currentPos - origin)
				end
			end
		end)

		local uisConn = UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				endDrag()
			end
		end)

		return function()
			heartbeatConn:Disconnect()
			uisConn:Disconnect()
		end
	end, { isDragging, endDrag } :: { unknown })

	local onInputBegan = useCallback(function(rbx: GuiObject, input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if stateConnRef.current then
				stateConnRef.current:Disconnect()
				stateConnRef.current = nil
			end

			local hostWidget = rbx:FindFirstAncestorWhichIsA("DockWidgetPluginGui")
			hostWidgetRef.current = hostWidget

			local origin = if hostWidget
				then hostWidget:GetRelativeMousePosition()
				else Vector2.new(input.Position.X, input.Position.Y)
			dragOriginRef.current = origin
			lastReportedPosRef.current = origin
			activeDragInputRef.current = input
			setIsDragging(true)

			stateConnRef.current = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if isInputFinished(input) then
					endDrag()
				end
			end)

			if props.onDragStart then
				props.onDragStart()
			end
		end
	end, { props.onDragStart, endDrag } :: { unknown })

	local onPointerMoved = useCallback(function(_rbx: GuiObject, input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local origin = dragOriginRef.current
		if origin == nil then
			return
		end
		local activeInput = activeDragInputRef.current
		if activeInput and isInputFinished(activeInput) then
			endDrag()
			return
		end
		-- When inside a DockWidgetPluginGui, GetRelativeMousePosition on Heartbeat
		-- is authoritative; this handles embedded ScreenGui contexts cleanly too.
		local current = if hostWidgetRef.current
			then hostWidgetRef.current:GetRelativeMousePosition()
			else Vector2.new(input.Position.X, input.Position.Y)
		if lastReportedPosRef.current ~= current then
			lastReportedPosRef.current = current
			onDragRef.current(current - origin)
		end
	end, { endDrag })

	local onPointerEnded = useCallback(function(_rbx: GuiObject, input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			endDrag()
		end
	end, { endDrag })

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

	-- While dragging, cover the overlay with an invisible input sink so moving
	-- over buttons or inputs underneath doesn't trigger hovers or steal clicks.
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
				[React.Event.InputBegan] = onPointerMoved,
				[React.Event.InputChanged] = onPointerMoved,
				[React.Event.InputEnded] = onPointerEnded,
			}),
		}, overlayGui)
	end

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
			[React.Event.InputChanged] = onPointerMoved,
			[React.Event.InputEnded] = onPointerEnded,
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

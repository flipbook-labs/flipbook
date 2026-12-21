local DragHandle = require("@root/Panels/DragHandle")
local React = require("@pkg/React")
local Sift = require("@pkg/Sift")
local types = require("@root/Panels/types")

local defaultProps = {
	dragHandleSize = 8, -- px
	minSize = Vector2.new(0, 0),
	maxSize = Vector2.new(math.huge, math.huge),
	minRemainingSize = Vector2.new(0, 0),
}

export type Props = {
	LayoutOrder: number?,
	children: { [string]: React.Node }?,
	dragHandles: { types.DragHandle }?,
	dragHandleSize: number?,
	hoverIconX: string?,
	hoverIconY: string?,
	initialSize: UDim2,
	minSize: Vector2?,
	maxSize: Vector2?,
	minRemainingSize: Vector2?,
	onResize: ((newSize: Vector2) -> ())?,
	onResizeEnd: ((newSize: Vector2) -> ())?,
}

type InternalProps = Props & typeof(defaultProps)

local function clampAxis(
	value: number,
	minVal: number,
	maxVal: number,
	parentVal: number?,
	minRemaining: number
): number
	local effectiveMax = maxVal
	if parentVal and parentVal > 0 and minRemaining > 0 then
		effectiveMax = math.min(effectiveMax, math.max(minVal, parentVal - minRemaining))
	end
	if effectiveMax < minVal then
		effectiveMax = minVal
	end
	return math.clamp(math.round(value), minVal, effectiveMax)
end

local function ResizablePanel(providedProps: Props)
	local props: InternalProps = Sift.Dictionary.merge(defaultProps, providedProps)

	local panelRef = React.useRef<<Frame?>>(nil)
	local dragStartSizeRef = React.useRef<<Vector2?>>(nil)

	local isWidthResizable = React.useMemo(function()
		if props.dragHandles then
			return Sift.Array.includes(props.dragHandles, types.DragHandle.Left)
				or Sift.Array.includes(props.dragHandles, types.DragHandle.Right)
		end
		return false
	end, { props.dragHandles })

	local isHeightResizable = React.useMemo(function()
		if props.dragHandles then
			return Sift.Array.includes(props.dragHandles, types.DragHandle.Top)
				or Sift.Array.includes(props.dragHandles, types.DragHandle.Bottom)
		end
		return false
	end, { props.dragHandles })

	local desiredSize, setDesiredSize = React.useState(function(): Vector2
		return Vector2.new(props.initialSize.Width.Offset, props.initialSize.Height.Offset)
	end)
	local parentSize, setParentSize = React.useState<<Vector2?>>(nil)

	React.useEffect(function(): (() -> ())?
		local panel = panelRef.current
		if not panel then
			return nil
		end

		local parentConnection: RBXScriptConnection? = nil
		local function bindParent(parent: Instance?)
			if parentConnection then
				parentConnection:Disconnect()
				parentConnection = nil
			end
			if parent and parent:IsA("GuiBase2d") then
				setParentSize(parent.AbsoluteSize)
				parentConnection = parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					setParentSize(parent.AbsoluteSize)
				end)
			else
				setParentSize(nil)
			end
		end

		bindParent(panel.Parent)
		local ancestryConnection = panel.AncestryChanged:Connect(function()
			bindParent(panel.Parent)
		end)

		return function()
			ancestryConnection:Disconnect()
			if parentConnection then
				parentConnection:Disconnect()
			end
		end
	end, {})

	local clampedSize = React.useMemo(
		function(): Vector2
			local width = if isWidthResizable
				then clampAxis(
					desiredSize.X,
					props.minSize.X,
					props.maxSize.X,
					if parentSize then parentSize.X else nil,
					props.minRemainingSize.X
				)
				else desiredSize.X
			local height = if isHeightResizable
				then clampAxis(
					desiredSize.Y,
					props.minSize.Y,
					props.maxSize.Y,
					if parentSize then parentSize.Y else nil,
					props.minRemainingSize.Y
				)
				else desiredSize.Y
			return Vector2.new(width, height)
		end,
		{
			desiredSize,
			isWidthResizable,
			isHeightResizable,
			props.minSize,
			props.maxSize,
			props.minRemainingSize,
			parentSize,
		} :: { unknown }
	)

	local clampedSizeRef = React.useRef(clampedSize)
	clampedSizeRef.current = clampedSize

	local onDragStart = React.useCallback(function()
		local panel = panelRef.current
		if panel then
			dragStartSizeRef.current = Vector2.new(
				if isWidthResizable then clampedSizeRef.current.X else panel.AbsoluteSize.X,
				if isHeightResizable then clampedSizeRef.current.Y else panel.AbsoluteSize.Y
			)
		else
			dragStartSizeRef.current = clampedSizeRef.current
		end
	end, { isWidthResizable, isHeightResizable } :: { unknown })

	local onHandleDragged = React.useCallback(function(handle: types.DragHandle, totalDelta: Vector2)
		local startSize = dragStartSizeRef.current
		if startSize == nil then
			return
		end

		local nextX = startSize.X
		local nextY = startSize.Y

		if handle == types.DragHandle.Right then
			nextX = startSize.X + totalDelta.X
		elseif handle == types.DragHandle.Left then
			nextX = startSize.X - totalDelta.X
		elseif handle == types.DragHandle.Bottom then
			nextY = startSize.Y + totalDelta.Y
		elseif handle == types.DragHandle.Top then
			nextY = startSize.Y - totalDelta.Y
		end

		setDesiredSize(Vector2.new(nextX, nextY))
	end, {})

	local onHandleDragEnd = React.useCallback(function()
		dragStartSizeRef.current = nil
		local settled = clampedSizeRef.current
		setDesiredSize(settled)
		if props.onResizeEnd then
			props.onResizeEnd(settled)
		end
	end, { props.onResizeEnd } :: { unknown })

	React.useEffect(function()
		if props.onResize then
			props.onResize(clampedSize)
		end
	end, { clampedSize, props.onResize } :: { unknown })

	local width = if isWidthResizable then UDim.new(0, clampedSize.X) else props.initialSize.Width
	local height = if isHeightResizable then UDim.new(0, clampedSize.Y) else props.initialSize.Height

	local dragHandles: { [string]: React.Node } = {}
	if props.dragHandles then
		for _, handle: types.DragHandle in props.dragHandles do
			dragHandles[handle] = React.createElement(DragHandle, {
				handle = handle,
				size = props.dragHandleSize,
				hoverIconX = props.hoverIconX,
				hoverIconY = props.hoverIconY,
				onDragStart = onDragStart,
				onDrag = function(totalDelta: Vector2)
					onHandleDragged(handle, totalDelta)
				end,
				onDragEnd = onHandleDragEnd,
			})
		end
	end

	return React.createElement("Frame", {
		LayoutOrder = props.LayoutOrder,
		Size = UDim2.new(width, height),
		BackgroundTransparency = 1,
		ref = panelRef,
	}, {
		DragHandles = React.createElement(React.Fragment, nil, dragHandles),

		Children = React.createElement("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
		}, props.children),
	})
end

return ResizablePanel

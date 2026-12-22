local DragHandle = require("@root/Panels/DragHandle")
local React = require("@pkg/React")
local Sift = require("@pkg/Sift")
local types = require("@root/Panels/types")

local defaultProps = {
	dragHandleSize = 8, -- px
	minSize = Vector2.new(0, 0),
	maxSize = Vector2.new(math.huge, math.huge),
	minRemainingSize = Vector2.new(0, 0),
	collapsedSize = Vector2.new(0, 0),
	collapseThreshold = 56, -- px dragged past minSize before snapping closed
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
	collapsible: boolean?,
	isCollapsed: boolean?,
	collapsedSize: Vector2?,
	collapseThreshold: number?,
	onCollapsedChange: ((isCollapsed: boolean) -> ())?,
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

local function getCollapseSnapPoint(minVal: number, collapsedVal: number, threshold: number): number
	local byThreshold = minVal - threshold
	local midpoint = collapsedVal + (minVal - collapsedVal) * 0.5
	return math.max(collapsedVal, math.min(byThreshold, midpoint))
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

	local internalCollapsed, setInternalCollapsed = React.useState(false)
	local isCollapsed = if props.isCollapsed ~= nil then props.isCollapsed else internalCollapsed
	local isCollapsedRef = React.useRef(isCollapsed)
	isCollapsedRef.current = isCollapsed

	local setCollapsed = React.useCallback(function(nextCollapsed: boolean)
		if isCollapsedRef.current == nextCollapsed then
			return
		end
		isCollapsedRef.current = nextCollapsed
		if props.isCollapsed == nil then
			setInternalCollapsed(nextCollapsed)
		end
		if props.onCollapsedChange then
			props.onCollapsedChange(nextCollapsed)
		end
	end, { props.isCollapsed, props.onCollapsedChange } :: { unknown })

	local desiredSize, setDesiredSize = React.useState(function(): Vector2
		return Vector2.new(props.initialSize.Width.Offset, props.initialSize.Height.Offset)
	end)
	local parentSize, setParentSize = React.useState<<Vector2?>>(nil)

	-- Sync desiredSize when saved settings finish loading after mount without
	-- overwriting an active drag.
	React.useEffect(function()
		if dragStartSizeRef.current == nil then
			setDesiredSize(Vector2.new(props.initialSize.Width.Offset, props.initialSize.Height.Offset))
		end
	end, { props.initialSize.Width.Offset, props.initialSize.Height.Offset } :: { unknown })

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
		if isCollapsedRef.current then
			dragStartSizeRef.current = Vector2.new(
				if isWidthResizable
					then props.collapsedSize.X
					elseif panel then panel.AbsoluteSize.X
					else clampedSizeRef.current.X,
				if isHeightResizable
					then props.collapsedSize.Y
					elseif panel then panel.AbsoluteSize.Y
					else clampedSizeRef.current.Y
			)
		elseif panel then
			dragStartSizeRef.current = Vector2.new(
				if isWidthResizable then clampedSizeRef.current.X else panel.AbsoluteSize.X,
				if isHeightResizable then clampedSizeRef.current.Y else panel.AbsoluteSize.Y
			)
		else
			dragStartSizeRef.current = clampedSizeRef.current
		end
	end, { isWidthResizable, isHeightResizable, props.collapsedSize } :: { unknown })

	local onHandleDragged = React.useCallback(
		function(handle: types.DragHandle, totalDelta: Vector2)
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

			if props.collapsible then
				local isHorizontalHandle = handle == types.DragHandle.Left or handle == types.DragHandle.Right
				local rawAxis = if isHorizontalHandle then nextX else nextY
				local minAxis = if isHorizontalHandle then props.minSize.X else props.minSize.Y
				local collapsedAxis = if isHorizontalHandle then props.collapsedSize.X else props.collapsedSize.Y
				local snapPoint = getCollapseSnapPoint(minAxis, collapsedAxis, props.collapseThreshold)

				if rawAxis <= snapPoint then
					setCollapsed(true)
					return
				else
					setCollapsed(false)
				end
			end

			setDesiredSize(Vector2.new(nextX, nextY))
		end,
		{
			props.collapsible,
			props.minSize,
			props.collapsedSize,
			props.collapseThreshold,
			setCollapsed,
		} :: { unknown }
	)

	local onHandleDragEnd = React.useCallback(function()
		dragStartSizeRef.current = nil
		if isCollapsedRef.current then
			return
		end
		local settled = clampedSizeRef.current
		setDesiredSize(settled)
		if props.onResizeEnd then
			props.onResizeEnd(settled)
		end
	end, { props.onResizeEnd } :: { unknown })

	React.useEffect(function()
		if not isCollapsed and props.onResize then
			props.onResize(clampedSize)
		end
	end, { isCollapsed, clampedSize, props.onResize } :: { unknown })

	local width = if isWidthResizable
		then UDim.new(0, if isCollapsed then props.collapsedSize.X else clampedSize.X)
		else props.initialSize.Width
	local height = if isHeightResizable
		then UDim.new(0, if isCollapsed then props.collapsedSize.Y else clampedSize.Y)
		else props.initialSize.Height

	local isHiddenWhenCollapsed = isCollapsed
		and ((isWidthResizable and props.collapsedSize.X == 0) or (isHeightResizable and props.collapsedSize.Y == 0))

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
		-- Stay above adjacent ZIndex=1 sibling panes (e.g. StoryPreview's
		-- ScrollView) so handles straddling the seam remain hit-testable.
		ZIndex = 2,
		ref = panelRef,
	}, {
		DragHandles = React.createElement(React.Fragment, nil, dragHandles),

		Children = React.createElement("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Visible = not isHiddenWhenCollapsed,
		}, props.children),
	})
end

return ResizablePanel

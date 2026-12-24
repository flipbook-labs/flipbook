local Selection = game:GetService("Selection")
local UserInputService = game:GetService("UserInputService")

local React = require("@pkg/React")

local ElementHighlight = require("@root/Inspector/ElementHighlight")
local findGuiObjectsAtPoint = require("@root/Inspector/findGuiObjectsAtPoint")
local types = require("@root/Inspector/types")
local useGuiBounds = require("@root/Inspector/useGuiBounds")

local HighlightVariant = types.HighlightVariant
local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useRef = React.useRef
local useState = React.useState

local SCROLL_WHEEL_STEP_PX = 48

export type Props = {
	isActive: boolean,
	storyRoot: Instance?,
	scrollingFrame: ScrollingFrame?,
	zoomScale: number?,
	canSelectInExplorer: boolean?,
	onSelectInstance: ((instance: GuiObject, isAdditive: boolean) -> ())?,
	onExit: (() -> ())?,
}

local function isAdditiveModifierDown(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.LeftMeta)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightMeta)
end

local function selectInExplorer(target: GuiObject, isAdditive: boolean)
	if not isAdditive then
		pcall(function()
			Selection:Set({ target })
		end)
		return
	end

	pcall(function()
		local current = Selection:Get()
		local nextSelection: { Instance } = {}
		local wasSelected = false
		for _, instance in current do
			if instance == target then
				wasSelected = true
			else
				table.insert(nextSelection, instance)
			end
		end

		if not wasSelected then
			table.insert(nextSelection, target)
		end

		Selection:Set(nextSelection)
	end)
end

local function findSelectedStoryElement(storyRoot: Instance): GuiObject?
	local ok, selected = pcall(function()
		return Selection:Get()
	end)
	if not ok or typeof(selected) ~= "table" then
		return nil
	end

	for _, instance in selected do
		if typeof(instance) == "Instance" and instance:IsA("GuiObject") and instance:IsDescendantOf(storyRoot) then
			return instance
		end
	end

	return nil
end

local function StoryInspector(props: Props): React.Node
	local overlayContainer, setOverlayContainer = useState<<Frame?>>(nil)
	local hoveredTarget, setHoveredTarget = useState<<GuiObject?>>(nil)
	local selectedTarget, setSelectedTarget = useState<<GuiObject?>>(nil)
	local lastPointerRef = useRef<<Vector2?>>(nil)

	local containerBounds = useGuiBounds(overlayContainer)
	local canSelectInExplorer = props.canSelectInExplorer ~= false

	local updateHoverAtPoint = useCallback(function(point: Vector2)
		if props.storyRoot == nil then
			setHoveredTarget(nil)
			return
		end

		local hits = findGuiObjectsAtPoint(props.storyRoot, point)
		setHoveredTarget(hits[1])
	end, { props.storyRoot })

	useEffect(function()
		if not props.isActive then
			lastPointerRef.current = nil
			setHoveredTarget(nil)
			return
		end

		if props.storyRoot == nil then
			setHoveredTarget(nil)
			setSelectedTarget(nil)
			return
		end

		if canSelectInExplorer then
			setSelectedTarget(findSelectedStoryElement(props.storyRoot))
		end
	end, { props.isActive, props.storyRoot, canSelectInExplorer } :: { unknown })

	useEffect(function(): (() -> ())?
		if not props.isActive or not canSelectInExplorer or props.storyRoot == nil then
			return nil
		end

		local connection = Selection.SelectionChanged:Connect(function()
			setSelectedTarget(findSelectedStoryElement(props.storyRoot))
		end)

		return function()
			connection:Disconnect()
		end
	end, { props.isActive, canSelectInExplorer, props.storyRoot } :: { unknown })

	useEffect(function(): (() -> ())?
		if not props.isActive or props.onExit == nil then
			return nil
		end

		local connection = UserInputService.InputBegan:Connect(function(input: InputObject)
			if input.KeyCode == Enum.KeyCode.Escape and props.onExit ~= nil then
				props.onExit()
			end
		end)

		return function()
			connection:Disconnect()
		end
	end, { props.isActive, props.onExit } :: { unknown })

	useEffect(function(): (() -> ())?
		if hoveredTarget == nil or props.storyRoot == nil then
			return nil
		end

		local connection = hoveredTarget.AncestryChanged:Connect(function()
			if not hoveredTarget:IsDescendantOf(props.storyRoot) then
				setHoveredTarget(nil)
			end
		end)

		return function()
			connection:Disconnect()
		end
	end, { hoveredTarget, props.storyRoot } :: { unknown })

	useEffect(function(): (() -> ())?
		if selectedTarget == nil or props.storyRoot == nil then
			return nil
		end

		local connection = selectedTarget.AncestryChanged:Connect(function()
			if not selectedTarget:IsDescendantOf(props.storyRoot) then
				setSelectedTarget(nil)
			end
		end)

		return function()
			connection:Disconnect()
		end
	end, { selectedTarget, props.storyRoot } :: { unknown })

	useEffect(function(): (() -> ())?
		if not props.isActive or props.scrollingFrame == nil then
			return nil
		end

		local connection = props.scrollingFrame:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			if lastPointerRef.current ~= nil then
				updateHoverAtPoint(lastPointerRef.current)
			end
		end)

		return function()
			connection:Disconnect()
		end
	end, { props.isActive, props.scrollingFrame, updateHoverAtPoint } :: { unknown })

	local onMouseMoved = useCallback(function(_rbx: Instance, x: number, y: number)
		local point = Vector2.new(x, y)
		lastPointerRef.current = point
		updateHoverAtPoint(point)
	end, { updateHoverAtPoint })

	local onInputChanged = useCallback(function(_rbx: Instance, input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			local point = Vector2.new(input.Position.X, input.Position.Y)
			lastPointerRef.current = point
			updateHoverAtPoint(point)
		elseif input.UserInputType == Enum.UserInputType.MouseWheel and props.scrollingFrame ~= nil then
			-- Forward wheel scrolling to the preview's ScrollingFrame since the
			-- capture layer intercepts pointer input while inspecting.
			local maxY =
				math.max(0, props.scrollingFrame.AbsoluteCanvasSize.Y - props.scrollingFrame.AbsoluteWindowSize.Y)
			local current = props.scrollingFrame.CanvasPosition
			local nextY = math.clamp(current.Y - input.Position.Z * SCROLL_WHEEL_STEP_PX, 0, maxY)
			props.scrollingFrame.CanvasPosition = Vector2.new(current.X, nextY)
		end
	end, { updateHoverAtPoint, props.scrollingFrame } :: { unknown })

	local onInputBegan = useCallback(function(_rbx: Instance, input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 or props.storyRoot == nil then
			return
		end

		local point = Vector2.new(input.Position.X, input.Position.Y)
		lastPointerRef.current = point

		local hits = findGuiObjectsAtPoint(props.storyRoot, point)
		local target: GuiObject? = hits[1]
		setHoveredTarget(target)

		if target == nil then
			return
		end

		local isAdditive = isAdditiveModifierDown()
		setSelectedTarget(target)

		if props.onSelectInstance then
			props.onSelectInstance(target, isAdditive)
		elseif canSelectInExplorer then
			selectInExplorer(target, isAdditive)
		end
	end, { props.storyRoot, props.onSelectInstance, canSelectInExplorer } :: { unknown })

	local onMouseLeave = useCallback(function()
		lastPointerRef.current = nil
		setHoveredTarget(nil)
	end, {})

	if not props.isActive then
		return nil
	end

	local zoomScale = props.zoomScale or 1
	local shouldShowSelected = selectedTarget ~= nil
		and selectedTarget ~= hoveredTarget
		and props.storyRoot ~= nil
		and selectedTarget:IsDescendantOf(props.storyRoot)

	-- lute-lint-ignore(no_any)
	local untypedOnInputBegan: any = onInputBegan
	-- lute-lint-ignore(no_any)
	local untypedOnInputChanged: any = onInputChanged
	-- lute-lint-ignore(no_any)
	local untypedOnMouseMoved: any = onMouseMoved
	-- lute-lint-ignore(no_any)
	local untypedOnMouseLeave: any = onMouseLeave

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 10,
		ref = setOverlayContainer,
	}, {
		CaptureLayer = e("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Active = true,
			Selectable = false,
			ZIndex = 1,
			[React.Event.InputBegan] = untypedOnInputBegan,
			[React.Event.InputChanged] = untypedOnInputChanged,
			[React.Event.MouseEnter] = untypedOnMouseMoved,
			[React.Event.MouseMoved] = untypedOnMouseMoved,
			[React.Event.MouseLeave] = untypedOnMouseLeave,
		}),

		SelectedHighlight = if shouldShowSelected
				and selectedTarget ~= nil
				and containerBounds ~= nil
			then e(ElementHighlight, {
				target = selectedTarget,
				containerBounds = containerBounds,
				variant = HighlightVariant.Selected,
				zoomScale = zoomScale,
				showBadges = hoveredTarget == nil,
				ZIndex = 2,
			})
			else nil,

		HoverHighlight = if hoveredTarget ~= nil and containerBounds ~= nil
			then e(ElementHighlight, {
				target = hoveredTarget,
				containerBounds = containerBounds,
				variant = HighlightVariant.Hover,
				zoomScale = zoomScale,
				showBadges = true,
				ZIndex = 4,
			})
			else nil,
	})
end

return React.memo(StoryInspector)

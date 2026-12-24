local Selection = game:GetService("Selection")

local FlipbookStorage = require("@workspace/flipbook-storage/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local tryGetService = FlipbookStorage.tryGetService

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useState = React.useState

local CLASS_ICON_SIZE = 16

export type ClassIcon = {
	Image: string,
	ImageRectOffset: Vector2,
	ImageRectSize: Vector2,
}

export type Props = {
	value: Instance?,
	onChanged: (instance: Instance?) -> (),
	LayoutOrder: number?,
	getClassIcon: ((className: string) -> ClassIcon?)?,
}

local function getStudioClassIcon(className: string): ClassIcon?
	local studioService = tryGetService("StudioService")
	if not studioService or not studioService:IsA("StudioService") then
		return nil
	end

	local ok, icon = pcall(studioService.GetClassIcon, studioService, className)
	if not ok or typeof(icon) ~= "table" then
		return nil
	end

	if
		typeof(icon.Image) == "string"
		and typeof(icon.ImageRectOffset) == "Vector2"
		and typeof(icon.ImageRectSize) == "Vector2"
	then
		return {
			Image = icon.Image,
			ImageRectOffset = icon.ImageRectOffset,
			ImageRectSize = icon.ImageRectSize,
		}
	end

	return nil
end

local function InstancePicker(props: Props)
	local isSelecting, setIsSelecting = useState(false)
	local isActive, setIsActive = useState(false)

	local resolveClassIcon: (className: string) -> ClassIcon? = if props.getClassIcon
		then props.getClassIcon
		else getStudioClassIcon
	local selectedClassName = if props.value then props.value.ClassName else nil

	local classIcon = useMemo(function(): ClassIcon?
		if not selectedClassName then
			return nil
		end
		return resolveClassIcon(selectedClassName)
	end, { selectedClassName, resolveClassIcon } :: { unknown })

	local onActivated = useCallback(function()
		if isSelecting then
			setIsActive(false)
			setIsSelecting(false)
		else
			setIsSelecting(true)
		end
	end, { isSelecting } :: { unknown })

	local onClear = useCallback(function()
		setIsActive(false)
		setIsSelecting(false)
		props.onChanged(nil)
	end, { props.onChanged } :: { unknown })

	local onStateChanged = useCallback(function(newState: Foundation.ControlState)
		setIsActive(
			newState == Foundation.Enums.ControlState.Hover or newState == Foundation.Enums.ControlState.Pressed
		)
		if newState == Foundation.Enums.ControlState.Disabled then
			setIsSelecting(false)
		end
	end, {})

	useEffect(function()
		if not isSelecting then
			return
		end

		local connection = Selection.SelectionChanged:Connect(function()
			local selected = Selection:Get()
			if selected[1] ~= nil then
				props.onChanged(selected[1])
				setIsSelecting(false)
			end
		end)

		return function()
			connection:Disconnect()
		end
	end, { isSelecting, props.onChanged } :: { unknown })

	local buttonIcon = if props.value ~= nil
		then Foundation.Enums.IconName.X
		else Foundation.Enums.IconName.MouseButtonLeft

	return e(Foundation.View, {
		tag = {
			["size-full-1000 row align-y-center gap-small bg-shift-100 radius-medium padding-x-small flex-between stroke-position-inner"] = true,
			["stroke-standard"] = not isActive,
			["stroke-thick"] = isActive or isSelecting,
			["stroke-default"] = not isSelecting,
			["stroke-system-emphasis"] = isSelecting,
		},
		onStateChanged = onStateChanged,
		stateLayer = {
			affordance = Foundation.Enums.StateLayerAffordance.None,
		},
		onActivated = onActivated,
		LayoutOrder = props.LayoutOrder,
	}, {
		Placeholder = if not props.value
			then e(Foundation.Text, {
				tag = "auto-x size-0-full content-muted text-body-small",
				LayoutOrder = 1,
				Text = "Select an Instance...",
			})
			else nil,

		Selection = if props.value
			then e(Foundation.View, {
				tag = "size-full shrink clip align-y-center row gap-small",
				LayoutOrder = 1,
			}, {
				ClassIcon = if classIcon
					then e("ImageLabel", {
						LayoutOrder = 1,
						BackgroundTransparency = 1,
						Size = UDim2.fromOffset(CLASS_ICON_SIZE, CLASS_ICON_SIZE),
						Image = classIcon.Image,
						ImageRectOffset = classIcon.ImageRectOffset,
						ImageRectSize = classIcon.ImageRectSize,
					})
					else nil,

				Labels = e(Foundation.View, {
					LayoutOrder = 2,
					tag = "size-full shrink clip align-y-center col gap-xsmall",
				}, {
					DisplayName = e(Foundation.Text, {
						tag = "size-full-0 auto-y text-align-x-left text-truncate-end content-default text-body-small",
						LayoutOrder = 1,
						Text = props.value.Name,
					}),

					FullName = e(Foundation.Text, {
						tag = "size-full-0 auto-y text-align-x-left text-truncate-end content-muted text-caption-small",
						LayoutOrder = 2,
						Text = props.value:GetFullName(),
					}),
				}),
			})
			else nil,

		PrimaryAction = e(Foundation.IconButton, {
			LayoutOrder = 2,
			icon = buttonIcon,
			size = Foundation.Enums.InputSize.XSmall,
			onActivated = if props.value ~= nil then onClear else onActivated,
		}),
	})
end

return React.memo(InstancePicker)

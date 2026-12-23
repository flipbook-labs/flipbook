local Selection = game:GetService("Selection")

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local DerivedStyleSheet = require("@root/Common/DerivedStyleSheet")

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useState = React.useState
local useTokens = Foundation.Hooks.useTokens

local INSTANCE_PICKER_TAG = "flipbook-instance-picker"
local HOVER_OR_PRESS_STROKE_SELECTOR = `.{INSTANCE_PICKER_TAG}:Hover::UIStroke, .{INSTANCE_PICKER_TAG}:Press::UIStroke`

export type Props = {
	value: Instance?,
	onChanged: (instance: Instance?) -> (),
	LayoutOrder: number?,
}

local function InstancePicker(props: Props)
	local tokens = useTokens()
	local isSelecting, setIsSelecting = useState(false)

	local styleRules = useMemo(function(): { [string]: DerivedStyleSheet.RuleDefinition }
		return {
			HoverOrPressStroke = {
				selector = HOVER_OR_PRESS_STROKE_SELECTOR,
				priority = 10,
				properties = {
					Thickness = tokens.Stroke.Thick,
				},
			},
		}
	end, { tokens.Stroke.Thick })

	local onActivated = useCallback(function()
		setIsSelecting(function(prev)
			return not prev
		end)
	end, {})

	local onClear = useCallback(function()
		setIsSelecting(false)
		props.onChanged(nil)
	end, { props.onChanged } :: { unknown })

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
			[`{INSTANCE_PICKER_TAG} size-full-1200 row align-y-center gap-small bg-shift-100 radius-medium padding-x-small flex-between stroke-position-inner`] = true,
			["stroke-standard"] = not isSelecting,
			["stroke-thick"] = isSelecting,
			["stroke-default"] = not isSelecting,
			["stroke-system-emphasis"] = isSelecting,
		},
		stateLayer = {
			affordance = Foundation.Enums.StateLayerAffordance.None,
		},
		onActivated = onActivated,
		LayoutOrder = props.LayoutOrder,
	}, {
		StyleSheet = e(DerivedStyleSheet, {
			rules = styleRules,
		}),

		Placeholder = if not props.value
			then e(Foundation.Text, {
				tag = "auto-x size-0-full content-muted text-body-small",
				LayoutOrder = 1,
				Text = "Select an Instance...",
			})
			else nil,

		Selection = if props.value
			then e(Foundation.View, {
				tag = "auto-x size-0-full align-y-center col gap-xsmall",
			}, {
				DisplayName = e(Foundation.Text, {
					tag = "auto-xy content-default text-body-small",
					LayoutOrder = 1,
					Text = props.value.Name,
				}),

				FullName = e(Foundation.Text, {
					tag = "auto-xy content-muted text-caption-small",
					LayoutOrder = 2,
					Text = props.value:GetFullName(),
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

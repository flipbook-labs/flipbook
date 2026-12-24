local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local computeBadgePlacement = require("@root/Inspector/computeBadgePlacement")
local types = require("@root/Inspector/types")
local useBrandAccent = require("@root/Common/useBrandAccent")
local useGuiBounds = require("@root/Inspector/useGuiBounds")

type GuiBounds = types.GuiBounds
type HighlightVariant = types.HighlightVariant

local HighlightVariant = types.HighlightVariant
local e = React.createElement
local useTokens = Foundation.Hooks.useTokens

local HOVER_FILL_TRANSPARENCY = 0.88
local STROKE_THICKNESS = 2

export type Props = {
	target: GuiObject,
	containerBounds: GuiBounds,
	variant: HighlightVariant,
	zoomScale: number,
	showBadges: boolean?,
	ZIndex: number?,
}

local function formatElementLabel(target: GuiObject): string
	if target.Name == target.ClassName then
		return target.Name
	end

	return `{target.Name} · {target.ClassName}`
end

local function ElementHighlight(props: Props): React.Node
	local tokens = useTokens()
	local brandAccent = useBrandAccent()
	local targetBounds = useGuiBounds(props.target)

	if targetBounds == nil or targetBounds.size.X <= 0 or targetBounds.size.Y <= 0 then
		return nil
	end

	local isHover = props.variant == HighlightVariant.Hover
	local accentColor = if isHover then tokens.Color.Extended.Turquoise.Turquoise_700 else brandAccent
	local textColor = tokens.Color.Extended.White.White_100
	local relativePosition = targetBounds.position - props.containerBounds.position
	local showBadges = if props.showBadges ~= nil then props.showBadges else isHover

	local placement = if showBadges
		then computeBadgePlacement({
			elementPosition = relativePosition,
			elementSize = targetBounds.size,
			containerSize = props.containerBounds.size,
		})
		else nil

	local effectiveScale = if props.zoomScale > 0 then props.zoomScale else 1
	local displayWidth = math.round(targetBounds.size.X / effectiveScale)
	local displayHeight = math.round(targetBounds.size.Y / effectiveScale)
	local badgeFont = tokens.Typography.CaptionSmall

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		Interactable = false,
		Selectable = false,
		ZIndex = props.ZIndex or 2,
	}, {
		Outline = e("Frame", {
			Position = UDim2.fromOffset(relativePosition.X, relativePosition.Y),
			Size = UDim2.fromOffset(targetBounds.size.X, targetBounds.size.Y),
			Rotation = targetBounds.rotation,
			BackgroundColor3 = accentColor.Color3,
			BackgroundTransparency = if isHover then HOVER_FILL_TRANSPARENCY else 1,
			BorderSizePixel = 0,
			Active = false,
			Interactable = false,
			Selectable = false,
			ZIndex = 1,
		}, {
			Stroke = e("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = accentColor.Color3,
				Transparency = accentColor.Transparency,
				Thickness = STROKE_THICKNESS,
			}),
		}),

		NameBadge = if showBadges and placement
			then e("TextLabel", {
				AnchorPoint = placement.nameAnchorPoint,
				Position = placement.namePosition,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromOffset(0, 0),
				BackgroundColor3 = accentColor.Color3,
				BackgroundTransparency = accentColor.Transparency,
				BorderSizePixel = 0,
				FontFace = badgeFont.Font,
				TextSize = badgeFont.FontSize,
				TextColor3 = textColor.Color3,
				TextTransparency = textColor.Transparency,
				Text = formatElementLabel(props.target),
				TextXAlignment = Enum.TextXAlignment.Left,
				Active = false,
				Interactable = false,
				Selectable = false,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", {
					CornerRadius = UDim.new(0, tokens.Radius.Small),
				}),
				Padding = e("UIPadding", {
					PaddingLeft = UDim.new(0, tokens.Padding.XSmall),
					PaddingRight = UDim.new(0, tokens.Padding.XSmall),
					PaddingTop = UDim.new(0, tokens.Padding.XXSmall),
					PaddingBottom = UDim.new(0, tokens.Padding.XXSmall),
				}),
			})
			else nil,

		DimensionsBadge = if showBadges
				and isHover
				and placement
			then e("TextLabel", {
				AnchorPoint = placement.dimensionsAnchorPoint,
				Position = placement.dimensionsPosition,
				AutomaticSize = Enum.AutomaticSize.XY,
				Size = UDim2.fromOffset(0, 0),
				BackgroundColor3 = accentColor.Color3,
				BackgroundTransparency = accentColor.Transparency,
				BorderSizePixel = 0,
				FontFace = badgeFont.Font,
				TextSize = badgeFont.FontSize,
				TextColor3 = textColor.Color3,
				TextTransparency = textColor.Transparency,
				Text = `{displayWidth} × {displayHeight}`,
				Active = false,
				Interactable = false,
				Selectable = false,
				ZIndex = 2,
			}, {
				Corner = e("UICorner", {
					CornerRadius = UDim.new(0, tokens.Radius.Small),
				}),
				Padding = e("UIPadding", {
					PaddingLeft = UDim.new(0, tokens.Padding.XSmall),
					PaddingRight = UDim.new(0, tokens.Padding.XSmall),
					PaddingTop = UDim.new(0, tokens.Padding.XXSmall),
					PaddingBottom = UDim.new(0, tokens.Padding.XXSmall),
				}),
			})
			else nil,
	})
end

return React.memo(ElementHighlight)

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local PlaybackMode = require("@root/Enums/PlaybackMode")
local types = require("@root/types")

local e = React.createElement

type PlaybackMode = types.PlaybackMode
type ViewportSize = types.ViewportSize

export type Props = {
	stageRef: { current: Frame? },
	viewport: ViewportSize?,
	mode: PlaybackMode,
	cursorPos: Vector2?,
	targetName: string,
}

local function StageViewport(props: Props)
	local stageSize = if props.viewport
		then UDim2.fromOffset(props.viewport.width, props.viewport.height)
		else UDim2.new(1, -24, 1, -24)

	local badgeVariant: Foundation.BadgeVariant = if props.mode == PlaybackMode.Recording
		then Foundation.Enums.BadgeVariant.Alert
		elseif props.mode == PlaybackMode.Playing then Foundation.Enums.BadgeVariant.Success
		elseif props.mode == PlaybackMode.Paused then Foundation.Enums.BadgeVariant.Warning
		else Foundation.Enums.BadgeVariant.Neutral

	local badgeText = if props.mode == PlaybackMode.Recording
		then "RECORDING"
		elseif props.mode == PlaybackMode.Playing then "PLAYING (LOCKED)"
		elseif props.mode == PlaybackMode.Paused then "PAUSED"
		else "EDIT"

	local sizeLabel = if props.viewport then `{props.viewport.width}x{props.viewport.height}` else "Fill Stage"

	return e("Frame", {
		BackgroundColor3 = Color3.fromRGB(18, 20, 26),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Size = UDim2.fromScale(1, 1),
	}, {
		TopOverlay = e("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 6),
			Size = UDim2.new(1, -20, 0, 22),
			ZIndex = 20,
		}, {
			Layout = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			ModeBadge = e(Foundation.Badge, {
				text = badgeText,
				variant = badgeVariant,
				LayoutOrder = 1,
			}),
			TargetInfo = e(Foundation.Text, {
				tag = "auto-xy text-caption-medium content-muted",
				Text = `{props.targetName}  •  {sizeLabel}`,
				LayoutOrder = 2,
			}),
		}),

		StageFrame = e("Frame", {
			ref = props.stageRef,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(28, 30, 36),
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Position = UDim2.new(0.5, 0, 0.5, 12),
			Size = if props.viewport then stageSize else UDim2.new(1, -24, 1, -40),
			ZIndex = 5,
		}, {
			Stroke = e("UIStroke", {
				Color = if props.mode == PlaybackMode.Recording
					then Color3.fromRGB(235, 78, 78)
					elseif props.mode == PlaybackMode.Playing then Color3.fromRGB(64, 198, 126)
					else Color3.fromRGB(68, 74, 88),
				Thickness = if props.mode == PlaybackMode.Edit then 1 else 2,
			}),
			CursorDot = if props.cursorPos and props.mode == PlaybackMode.Playing
				then e("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = Color3.fromRGB(240, 82, 82),
					BackgroundTransparency = 0.25,
					BorderSizePixel = 0,
					Interactable = false,
					Position = UDim2.fromOffset(props.cursorPos.X, props.cursorPos.Y),
					Size = UDim2.fromOffset(16, 16),
					ZIndex = 1000,
				}, {
					Corner = e("UICorner", {
						CornerRadius = UDim.new(1, 0),
					}),
					Ring = e("UIStroke", {
						Color = Color3.fromRGB(255, 255, 255),
						Thickness = 2,
					}),
				})
				else nil,
		}),
	})
end

return StageViewport

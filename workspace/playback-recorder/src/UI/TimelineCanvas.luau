local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local StepKind = require("@root/Enums/StepKind")
local StepStatus = require("@root/Enums/StepStatus")
local types = require("@root/types")

local e = React.createElement
local useTokens = Foundation.Hooks.useTokens

type JourneyStep = types.JourneyStep
type StepStatus = types.StepStatus
type DragMode = "scrub" | "step"

export type Props = {
	steps: { JourneyStep },
	selectedStepId: string?,
	stepStatuses: { [string]: StepStatus },
	playheadTime: number,
	duration: number,
	pixelsPerSecond: number,
	isLocked: boolean,
	hasCustomActions: boolean,
	onSelectStep: (stepId: string) -> (),
	onMoveStep: (stepId: string, newTime: number) -> (),
	onScrub: (newTime: number) -> (),
	onZoomChange: (newPixelsPerSecond: number) -> (),
	onAddAssert: () -> (),
	onAddAction: () -> (),
}

local TRACK_LIST_WIDTH = 148
local RULER_HEIGHT = 26
local ROW_HEIGHT = 32
local LEFT_PADDING = 18

type TrackDef = {
	id: string,
	label: string,
	badgeColor: Color3,
	matches: (step: JourneyStep) -> boolean,
}

local TRACKS: { TrackDef } = {
	{
		id = "summary",
		label = "All Steps",
		badgeColor = Color3.fromRGB(160, 170, 190),
		matches = function()
			return true
		end,
	},
	{
		id = "clicks",
		label = "Clicks",
		badgeColor = Color3.fromRGB(76, 154, 255),
		matches = function(step)
			return step.kind == StepKind.Click
		end,
	},
	{
		id = "typing",
		label = "Text Input",
		badgeColor = Color3.fromRGB(72, 201, 138),
		matches = function(step)
			return step.kind == StepKind.Type
		end,
	},
	{
		id = "assertions",
		label = "Assertions",
		badgeColor = Color3.fromRGB(245, 179, 66),
		matches = function(step)
			return step.kind == StepKind.AssertVisible or step.kind == StepKind.AssertGone
		end,
	},
	{
		id = "actions",
		label = "Actions",
		badgeColor = Color3.fromRGB(178, 122, 255),
		matches = function(step)
			return step.kind == StepKind.Action
		end,
	},
}

local function getStepColor(step: JourneyStep, status: StepStatus?): Color3
	if status == StepStatus.Running then
		return Color3.fromRGB(255, 255, 255)
	elseif status == StepStatus.Passed then
		return Color3.fromRGB(56, 208, 128)
	elseif status == StepStatus.Failed then
		return Color3.fromRGB(242, 85, 85)
	end

	if step.kind == StepKind.Click then
		return Color3.fromRGB(76, 154, 255)
	elseif step.kind == StepKind.Type then
		return Color3.fromRGB(72, 201, 138)
	elseif step.kind == StepKind.Action then
		return Color3.fromRGB(178, 122, 255)
	else
		return Color3.fromRGB(245, 179, 66)
	end
end

local function TimelineCanvas(props: Props)
	local tokens = useTokens()
	local canvasRef = React.useRef<<Frame?>>(nil)
	local dragModeRef = React.useRef<<DragMode?>>(nil)
	local draggingStepIdRef = React.useRef<<string?>>(nil)

	local totalSeconds = math.max(6, math.ceil(props.duration + 2))
	local contentWidth = math.max(560, LEFT_PADDING * 2 + totalSeconds * props.pixelsPerSecond)

	local function timeToX(timeSeconds: number): number
		return LEFT_PADDING + math.floor(timeSeconds * props.pixelsPerSecond + 0.5)
	end

	local function xToTime(absMouseX: number): number
		local canvas = canvasRef.current
		if not canvas then
			return 0
		end
		local localX = absMouseX - canvas.AbsolutePosition.X - LEFT_PADDING
		local rawTime = math.max(0, localX / props.pixelsPerSecond)
		return math.floor(rawTime * 10 + 0.5) / 10
	end

	local function handlePointerMove(input: InputObject)
		if props.isLocked or input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		local mode = dragModeRef.current
		if not mode then
			return
		end
		local newTime = xToTime(input.Position.X)
		if mode == "scrub" then
			props.onScrub(newTime)
		elseif mode == "step" and draggingStepIdRef.current then
			props.onMoveStep(draggingStepIdRef.current, newTime)
		end
	end

	local function handlePointerEnd(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragModeRef.current = nil
			draggingStepIdRef.current = nil
		end
	end

	local rulerTicks: { [string]: React.Node } = {}
	local minorStep = 0.5
	local tickCount = math.floor(totalSeconds / minorStep)
	for index = 0, tickCount do
		local timeValue = index * minorStep
		local isMajor = index % 2 == 0
		local x = timeToX(timeValue)
		rulerTicks[`Tick_{index}`] = e("Frame", {
			BackgroundColor3 = if isMajor then Color3.fromRGB(145, 152, 168) else Color3.fromRGB(80, 86, 98),
			BorderSizePixel = 0,
			Position = UDim2.new(0, x, 1, if isMajor then -10 else -6),
			Size = UDim2.fromOffset(1, if isMajor then 10 else 6),
		})
		if isMajor then
			rulerTicks[`Label_{index}`] = e("TextLabel", {
				BackgroundTransparency = 1,
				Font = Enum.Font.RobotoMono,
				Text = string.format("%.1fs", timeValue),
				TextColor3 = Color3.fromRGB(168, 175, 190),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(x + 4, 2),
				Size = UDim2.fromOffset(44, 14),
			})
		end
	end

	local gridLines: { [string]: React.Node } = {}
	for second = 0, totalSeconds do
		local x = timeToX(second)
		gridLines[`Grid_{second}`] = e("Frame", {
			BackgroundColor3 = Color3.fromRGB(52, 56, 66),
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x, 0),
			Size = UDim2.new(0, 1, 1, 0),
			ZIndex = 1,
		})
	end

	local trackLabels: { [string]: React.Node } = {
		Layout = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}
	local trackLanes: { [string]: React.Node } = {
		Layout = e("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}

	for trackIndex, track in TRACKS do
		local isSummary = track.id == "summary"
		local rowBg = if isSummary
			then Color3.fromRGB(36, 39, 48)
			elseif trackIndex % 2 == 0 then Color3.fromRGB(28, 30, 37)
			else Color3.fromRGB(32, 35, 42)

		local count = 0
		local markers: { [string]: React.Node } = {}

		for _, step in props.steps do
			if not track.matches(step) then
				continue
			end
			count += 1
			local x = timeToX(step.time)
			local isSelected = props.selectedStepId == step.id
			local status: StepStatus? = props.stepStatuses[step.id]
			local color = getStepColor(step, status)

			if isSummary then
				markers[`Marker_{step.id}`] = e("TextButton", {
					AutoButtonColor = false,
					BackgroundColor3 = color,
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0, x, 0.5, 0),
					Size = UDim2.fromOffset(if isSelected then 10 else 8, if isSelected then 10 else 8),
					Rotation = 45,
					Text = "",
					ZIndex = if isSelected then 12 else 8,
					[React.Event.InputBegan] = function(_, input: InputObject)
						if input.UserInputType == Enum.UserInputType.MouseButton1 then
							props.onSelectStep(step.id)
							if not props.isLocked then
								dragModeRef.current = "step"
								draggingStepIdRef.current = step.id
							end
						end
					end,
				}, {
					Stroke = if isSelected
						then e("UIStroke", {
							Color = Color3.fromRGB(255, 255, 255),
							Thickness = 2,
						})
						else nil,
				})
			else
				markers[`Marker_{step.id}`] = e("TextButton", {
					AutoButtonColor = false,
					BackgroundColor3 = color,
					BackgroundTransparency = if isSelected then 0 else 0.16,
					BorderSizePixel = 0,
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, x - 6, 0.5, 0),
					Size = UDim2.fromOffset(124, 20),
					Text = "",
					ZIndex = if isSelected then 12 else 8,
					[React.Event.InputBegan] = function(_, input: InputObject)
						if input.UserInputType == Enum.UserInputType.MouseButton1 then
							props.onSelectStep(step.id)
							if not props.isLocked then
								dragModeRef.current = "step"
								draggingStepIdRef.current = step.id
							end
						end
					end,
				}, {
					Corner = e("UICorner", {
						CornerRadius = UDim.new(0, 5),
					}),
					Stroke = e("UIStroke", {
						Color = if isSelected then Color3.fromRGB(255, 255, 255) else color,
						Thickness = if isSelected then 2 else 1,
						Transparency = if isSelected then 0 else 0.45,
					}),
					Label = e("TextLabel", {
						BackgroundTransparency = 1,
						Font = Enum.Font.BuilderSansMedium,
						Text = step.label,
						TextColor3 = if status == StepStatus.Running
							then Color3.fromRGB(20, 22, 28)
							else Color3.fromRGB(245, 247, 252),
						TextSize = 11,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						Position = UDim2.fromOffset(7, 0),
						Size = UDim2.new(1, -10, 1, 0),
					}),
				})
			end
		end

		trackLabels[`Row_{track.id}`] = e("Frame", {
			BackgroundColor3 = rowBg,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
			LayoutOrder = trackIndex,
		}, {
			BottomLine = e("Frame", {
				BackgroundColor3 = Color3.fromRGB(52, 56, 66),
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 1, -1),
				Size = UDim2.new(1, 0, 0, 1),
			}),
			Dot = e("Frame", {
				BackgroundColor3 = track.badgeColor,
				BorderSizePixel = 0,
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.fromOffset(8, 8),
			}, {
				Corner = e("UICorner", {
					CornerRadius = UDim.new(1, 0),
				}),
			}),
			Name = e("TextLabel", {
				BackgroundTransparency = 1,
				Font = if isSummary then Enum.Font.BuilderSansBold else Enum.Font.BuilderSansMedium,
				Text = track.label,
				TextColor3 = Color3.fromRGB(228, 232, 240),
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Left,
				Position = UDim2.fromOffset(25, 0),
				Size = UDim2.new(1, -56, 1, 0),
			}),
			Count = e("TextLabel", {
				BackgroundTransparency = 1,
				Font = Enum.Font.RobotoMono,
				Text = `{count}`,
				TextColor3 = Color3.fromRGB(140, 148, 165),
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Right,
				Position = UDim2.new(1, -30, 0, 0),
				Size = UDim2.fromOffset(22, ROW_HEIGHT),
			}),
		})

		trackLanes[`Lane_{track.id}`] = e("Frame", {
			BackgroundColor3 = rowBg,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
			LayoutOrder = trackIndex,
			ZIndex = 4,
		}, {
			BottomLine = e("Frame", {
				BackgroundColor3 = Color3.fromRGB(52, 56, 66),
				BorderSizePixel = 0,
				Position = UDim2.new(0, 0, 1, -1),
				Size = UDim2.new(1, 0, 0, 1),
			}),
			Markers = e("Folder", nil, markers),
		})
	end

	local playheadX = timeToX(props.playheadTime)
	local zoomBinding, setZoomBinding = React.useBinding(props.pixelsPerSecond)
	React.useEffect(function()
		setZoomBinding(props.pixelsPerSecond)
	end, { props.pixelsPerSecond })

	local tracksHeight = RULER_HEIGHT + #TRACKS * ROW_HEIGHT

	return e("Frame", {
		BackgroundColor3 = tokens.Color.Surface.Surface_100.Color3,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		[React.Event.InputChanged] = function(_, input: InputObject)
			handlePointerMove(input)
		end,
		[React.Event.InputEnded] = function(_, input: InputObject)
			handlePointerEnd(input)
		end,
	}, {
		Split = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, -30),
		}, {
			TrackList = e("Frame", {
				BackgroundColor3 = Color3.fromRGB(26, 28, 34),
				BorderSizePixel = 0,
				Size = UDim2.new(0, TRACK_LIST_WIDTH, 1, 0),
			}, {
				Header = e("Frame", {
					BackgroundColor3 = Color3.fromRGB(34, 37, 46),
					BorderSizePixel = 0,
					Size = UDim2.new(1, 0, 0, RULER_HEIGHT),
				}, {
					Title = e("TextLabel", {
						BackgroundTransparency = 1,
						Font = Enum.Font.BuilderSansBold,
						Text = "TRACKS",
						TextColor3 = Color3.fromRGB(150, 158, 174),
						TextSize = 11,
						TextXAlignment = Enum.TextXAlignment.Left,
						Position = UDim2.fromOffset(12, 0),
						Size = UDim2.new(1, -16, 1, 0),
					}),
					BottomBorder = e("Frame", {
						BackgroundColor3 = Color3.fromRGB(58, 63, 74),
						BorderSizePixel = 0,
						Position = UDim2.new(0, 0, 1, -1),
						Size = UDim2.new(1, 0, 0, 1),
					}),
				}),
				Rows = e("Frame", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(0, RULER_HEIGHT),
					Size = UDim2.new(1, 0, 1, -RULER_HEIGHT),
				}, trackLabels),
				RightBorder = e("Frame", {
					BackgroundColor3 = Color3.fromRGB(60, 65, 76),
					BorderSizePixel = 0,
					Position = UDim2.new(1, -1, 0, 0),
					Size = UDim2.new(0, 1, 1, 0),
					ZIndex = 20,
				}),
			}),

			TimelineScroll = e("ScrollingFrame", {
				BackgroundColor3 = Color3.fromRGB(24, 26, 32),
				BorderSizePixel = 0,
				CanvasSize = UDim2.fromOffset(contentWidth, tracksHeight),
				Position = UDim2.fromOffset(TRACK_LIST_WIDTH, 0),
				Size = UDim2.new(1, -TRACK_LIST_WIDTH, 1, 0),
				ScrollBarThickness = 6,
				ScrollingDirection = Enum.ScrollingDirection.X,
				BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				MidImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
				TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
			}, {
				Canvas = e("Frame", {
					ref = canvasRef,
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(contentWidth, tracksHeight),
				}, {
					Ruler = e("TextButton", {
						AutoButtonColor = false,
						BackgroundColor3 = Color3.fromRGB(34, 37, 46),
						BorderSizePixel = 0,
						Size = UDim2.new(1, 0, 0, RULER_HEIGHT),
						Text = "",
						ZIndex = 10,
						[React.Event.InputBegan] = function(_, input: InputObject)
							if not props.isLocked and input.UserInputType == Enum.UserInputType.MouseButton1 then
								dragModeRef.current = "scrub"
								props.onScrub(xToTime(input.Position.X))
							end
						end,
					}, {
						Ticks = e("Folder", nil, rulerTicks),
						BottomBorder = e("Frame", {
							BackgroundColor3 = Color3.fromRGB(58, 63, 74),
							BorderSizePixel = 0,
							Position = UDim2.new(0, 0, 1, -1),
							Size = UDim2.new(1, 0, 0, 1),
						}),
					}),

					Grid = e("Frame", {
						BackgroundTransparency = 1,
						Position = UDim2.fromOffset(0, RULER_HEIGHT),
						Size = UDim2.new(1, 0, 1, -RULER_HEIGHT),
						ZIndex = 2,
					}, gridLines),

					Lanes = e("Frame", {
						BackgroundTransparency = 1,
						Position = UDim2.fromOffset(0, RULER_HEIGHT),
						Size = UDim2.new(1, 0, 0, #TRACKS * ROW_HEIGHT),
						ZIndex = 4,
					}, trackLanes),

					Playhead = e("Frame", {
						BackgroundColor3 = Color3.fromRGB(240, 82, 82),
						BorderSizePixel = 0,
						Position = UDim2.fromOffset(playheadX, 0),
						Size = UDim2.new(0, 2, 1, 0),
						ZIndex = 30,
					}, {
						Head = e("Frame", {
							BackgroundColor3 = Color3.fromRGB(240, 82, 82),
							BorderSizePixel = 0,
							AnchorPoint = Vector2.new(0.5, 0),
							Position = UDim2.fromOffset(1, 0),
							Size = UDim2.fromOffset(12, 13),
							ZIndex = 31,
						}, {
							Corner = e("UICorner", {
								CornerRadius = UDim.new(0, 3),
							}),
						}),
					}),
				}),
			}),
		}),

		FooterBar = e("Frame", {
			BackgroundColor3 = Color3.fromRGB(30, 33, 40),
			BorderSizePixel = 0,
			Position = UDim2.new(0, 0, 1, -30),
			Size = UDim2.new(1, 0, 0, 30),
		}, {
			TopBorder = e("Frame", {
				BackgroundColor3 = Color3.fromRGB(56, 60, 70),
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 1),
			}),
			LeftButtons = e("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(10, 0),
				Size = UDim2.new(0, 320, 1, 0),
			}, {
				Layout = e("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 6),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				AddAssert = e(Foundation.Button, {
					text = "+ Assert",
					size = Foundation.Enums.ButtonSize.XSmall,
					variant = Foundation.Enums.ButtonVariant.Standard,
					isDisabled = props.isLocked,
					onActivated = props.onAddAssert,
					LayoutOrder = 1,
				}),
				AddAction = if props.hasCustomActions
					then e(Foundation.Button, {
						text = "+ Action",
						size = Foundation.Enums.ButtonSize.XSmall,
						variant = Foundation.Enums.ButtonVariant.Standard,
						isDisabled = props.isLocked,
						onActivated = props.onAddAction,
						LayoutOrder = 2,
					})
					else nil,
				Hint = e("TextLabel", {
					BackgroundTransparency = 1,
					Font = Enum.Font.BuilderSans,
					Text = if props.isLocked then "Timeline locked during playback" else "Scrub ruler or drag markers",
					TextColor3 = Color3.fromRGB(142, 150, 166),
					TextSize = 11,
					Size = UDim2.fromOffset(180, 20),
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = 3,
				}),
			}),
			ZoomControls = e("Frame", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(210, 24),
			}, {
				Layout = e("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 8),
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				Label = e("TextLabel", {
					BackgroundTransparency = 1,
					Font = Enum.Font.RobotoMono,
					Text = `Zoom {math.floor(props.pixelsPerSecond)}px/s`,
					TextColor3 = Color3.fromRGB(168, 175, 190),
					TextSize = 11,
					Size = UDim2.fromOffset(78, 20),
					TextXAlignment = Enum.TextXAlignment.Right,
					LayoutOrder = 1,
				}),
				SliderHolder = e("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.fromOffset(120, 20),
					LayoutOrder = 2,
				}, {
					Slider = e(Foundation.Slider, {
						value = zoomBinding,
						range = NumberRange.new(80, 260),
						step = 10,
						size = Foundation.Enums.InputSize.XSmall,
						knobVisibility = Foundation.Enums.Visibility.Always,
						variant = Foundation.Enums.SliderVariant.Standard,
						onValueChanged = function(value: number)
							props.onZoomChange(value)
						end,
					}),
				}),
			}),
		}),
	})
end

return TimelineCanvas

local Foundation = require("@rbxpkg/Foundation")
local Highlighter = require("@pkg/Highlighter")
local React = require("@pkg/React")
local Sift = require("@pkg/Sift")

local SelectableTextLabel = require("@root/Common/SelectableTextLabel")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

local ButtonVariant = Foundation.Enums.ButtonVariant
local InputSize = Foundation.Enums.InputSize

local e = React.createElement
local useEffect = React.useEffect
local useMemo = React.useMemo
local useState = React.useState
local useTokens = Foundation.Hooks.useTokens

local function getLineNumbers(str: string): string
	return Sift.List.reduce(str:split("\n"), function(accumulator, _item, index)
		return if index == 1 then tostring(index) else `{accumulator}\n{index}`
	end, "")
end

export type Props = {
	source: string,
	sourceColor: Color3?,
	highlightedLines: { [number]: boolean }?,
	onLineActivated: ((lineNumber: number) -> ())?,
	layoutOrder: number?,
}

local function CodeBlock(props: Props)
	local tokens = useTokens()

	local isFocused, setIsFocused = React.useBinding(false)
	local isSelectingText, setIsSelectingText = useState(false)

	local hasHighlightedLines = props.highlightedLines ~= nil and next(props.highlightedLines) ~= nil
	local hasLineRows = hasHighlightedLines or props.onLineActivated ~= nil

	useEffect(function()
		setIsSelectingText(false)
	end, { props.source, hasLineRows } :: { unknown })

	local sourceColor = useMemo(function()
		return if props.sourceColor then props.sourceColor else tokens.Color.Content.Default.Color3
	end, { props.sourceColor, tokens } :: { unknown })

	local highlightedRichLines = useMemo(function(): { string }?
		if props.sourceColor then
			return nil
		end
		return Highlighter.buildRichTextLines({
			src = props.source,
		})
	end, { props.source, props.sourceColor } :: { unknown })

	local source = useMemo(function()
		if highlightedRichLines then
			return table.concat(highlightedRichLines, "\n")
		end
		return props.source
	end, { props.source, highlightedRichLines } :: { unknown })

	local selectableContent = e(Foundation.View, {
		LayoutOrder = 2,
		tag = "size-full-0 auto-y gap-medium row padding-x-medium",
	}, {
		LineNumbers = e("TextLabel", {
			LayoutOrder = nextLayoutOrder(),
			AutomaticSize = Enum.AutomaticSize.XY,
			Text = getLineNumbers(source),
			TextSize = tokens.Typography.BodyMedium.FontSize,
			LineHeight = 1,
			BackgroundTransparency = 1,
			Font = Enum.Font.RobotoMono,
			TextColor3 = tokens.Color.Content.Muted.Color3,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),

		SourceCodeWrapper = e(Foundation.ScrollView, {
			tag = "size-full-0 auto-y shrink",
			scroll = {
				AutomaticSize = Enum.AutomaticSize.Y,
				AutomaticCanvasSize = Enum.AutomaticSize.XY,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollingDirection = Enum.ScrollingDirection.X,
				HorizontalScrollBarInset = Enum.ScrollBarInset.Always,
			},
			layout = {
				FillDirection = Enum.FillDirection.Vertical,
			},
			LayoutOrder = nextLayoutOrder(),
		}, {
			SourceCode = e(SelectableTextLabel, {
				RichText = true,
				LayoutOrder = nextLayoutOrder(),
				AutomaticSize = Enum.AutomaticSize.XY,
				Text = isFocused:map(function(value: boolean)
					return if value == true then props.source else source
				end),
				TextColor3 = sourceColor,
				TextSize = tokens.Typography.BodyMedium.FontSize,
				TextWrapped = false,
				LineHeight = 1,
				Font = Enum.Font.RobotoMono,
				[React.Event.Focused] = function()
					setIsFocused(true)
				end,
				[React.Event.FocusLost] = function()
					setIsFocused(false)
				end,
			}),
		}),
	})

	if hasLineRows then
		local body: React.Node
		if isSelectingText then
			body = selectableContent
		else
			local rawLines = props.source:split("\n")
			local richLines = highlightedRichLines or rawLines
			local lineCount = #rawLines
			local gutterWidth = math.max(24, #tostring(lineCount) * 9 + 8)
			local fontSize = tokens.Typography.BodyMedium.FontSize
			local rowHeight = math.ceil(fontSize * 1.6)
			local alertColor = tokens.Color.ActionAlert.Foreground.Color3
			local mutedColor = tokens.Color.Content.Muted.Color3
			local highlighted = props.highlightedLines or {}

			local rows: { [string]: React.Node } = {}
			for index = 1, lineCount do
				local isHighlighted = highlighted[index] == true
				local lineText = richLines[index] or ""

				local rowChildren = {
					Layout = e("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, 10),
					}),

					Padding = e("UIPadding", {
						PaddingRight = UDim.new(0, 12),
					}),

					Accent = e("Frame", {
						LayoutOrder = 1,
						Size = UDim2.new(0, 3, 1, 0),
						BackgroundColor3 = alertColor,
						BackgroundTransparency = if isHighlighted then 0 else 1,
						BorderSizePixel = 0,
					}),

					LineNumber = e("TextLabel", {
						LayoutOrder = 2,
						Size = UDim2.fromOffset(gutterWidth, rowHeight),
						BackgroundTransparency = 1,
						Font = Enum.Font.RobotoMono,
						Text = tostring(index),
						TextSize = fontSize,
						TextColor3 = if isHighlighted then alertColor else mutedColor,
						TextXAlignment = Enum.TextXAlignment.Right,
						TextYAlignment = Enum.TextYAlignment.Center,
					}),

					Code = e("TextLabel", {
						LayoutOrder = 3,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromOffset(0, rowHeight),
						BackgroundTransparency = 1,
						Font = Enum.Font.RobotoMono,
						RichText = highlightedRichLines ~= nil,
						Text = lineText,
						TextColor3 = sourceColor,
						TextSize = fontSize,
						TextWrapped = false,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Center,
					}),
				}

				if props.onLineActivated then
					rows[`Line_{index}`] = e("TextButton", {
						LayoutOrder = index,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.new(1, 0, 0, rowHeight),
						AutoButtonColor = false,
						BackgroundColor3 = alertColor,
						BackgroundTransparency = if isHighlighted then 0.86 else 1,
						BorderSizePixel = 0,
						Text = "",
						[React.Event.Activated] = function()
							if props.onLineActivated then
								props.onLineActivated(index)
							end
						end,
					}, rowChildren)
				else
					rows[`Line_{index}`] = e("Frame", {
						LayoutOrder = index,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.new(1, 0, 0, rowHeight),
						BackgroundColor3 = alertColor,
						BackgroundTransparency = if isHighlighted then 0.86 else 1,
						BorderSizePixel = 0,
					}, rowChildren)
				end
			end

			body = e(Foundation.ScrollView, {
				LayoutOrder = 2,
				tag = "size-full-0 auto-y",
				scroll = {
					AutomaticSize = Enum.AutomaticSize.Y,
					AutomaticCanvasSize = Enum.AutomaticSize.XY,
					CanvasSize = UDim2.fromScale(1, 0),
					ScrollingDirection = Enum.ScrollingDirection.X,
					HorizontalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
				},
				layout = {
					FillDirection = Enum.FillDirection.Vertical,
				},
			}, rows)
		end

		return e(Foundation.View, {
			tag = "size-full-0 auto-y col bg-surface-100 radius-medium padding-y-medium gap-xsmall",
			LayoutOrder = props.layoutOrder,
		}, {
			Toolbar = e(Foundation.View, {
				LayoutOrder = 1,
				tag = "size-full-0 auto-y row align-x-right padding-x-medium",
			}, {
				SelectToggle = e(Foundation.Button, {
					text = if isSelectingText then "Show lines" else "Select text",
					variant = ButtonVariant.Utility,
					size = InputSize.XSmall,
					testId = "toggle-select-source",
					onActivated = function()
						setIsSelectingText(function(prev)
							return not prev
						end)
					end,
				}),
			}),

			Body = body,
		})
	end

	return e(Foundation.View, {
		tag = "size-full-0 auto-y bg-surface-200 radius-medium padding-y-medium",
		LayoutOrder = props.layoutOrder,
	}, {
		Content = selectableContent,
	})
end

return CodeBlock

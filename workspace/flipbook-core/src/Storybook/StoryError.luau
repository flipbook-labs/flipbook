local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local CodeBlock = require("@root/Common/CodeBlock")
local SelectableTextLabel = require("@root/Common/SelectableTextLabel")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")
local useModuleSource = require("@root/Common/useModuleSource")

local locateErrorInSource = FlipbookStoryteller.locateErrorInSource
local parseStoryError = FlipbookStoryteller.parseStoryError

local ButtonVariant = Foundation.Enums.ButtonVariant
local IconName = Foundation.Enums.IconName
local IconSize = Foundation.Enums.IconSize
local InputSize = Foundation.Enums.InputSize

local e = React.createElement
local useEffect = React.useEffect
local useMemo = React.useMemo
local useState = React.useState
local useTokens = Foundation.Hooks.useTokens

export type Props = {
	LayoutOrder: number?,
	errorMessage: string,
	storyModule: ModuleScript?,
	onOpenScript: ((lineNumber: number?) -> ())?,
	title: string?,
	sourceTitle: string?,
}

local function formatHighlightedLinesHint(lines: { [number]: boolean }): string?
	local sorted: { number } = {}
	for lineNumber in lines do
		table.insert(sorted, lineNumber)
	end
	if #sorted == 0 then
		return nil
	end

	table.sort(sorted)
	if #sorted == 1 then
		return `Line {sorted[1]} highlighted.`
	end

	local labels: { string } = {}
	for _, lineNumber in sorted do
		table.insert(labels, tostring(lineNumber))
	end
	return `Lines {table.concat(labels, ", ")} highlighted.`
end

local function StoryError(props: Props)
	local tokens = useTokens()
	local isStackExpanded, setIsStackExpanded = useState(false)

	useEffect(function()
		setIsStackExpanded(false)
	end, { props.errorMessage, props.storyModule } :: { unknown })

	local parsed = parseStoryError(props.errorMessage)
	local storySource = useModuleSource(props.storyModule)
	local moduleFullName = if props.storyModule then props.storyModule:GetFullName() else nil

	local located = useMemo(
		function()
			if not storySource then
				return {
					lines = {} :: { [number]: boolean },
					firstLine = nil :: number?,
				}
			end

			local moduleName = if props.storyModule then props.storyModule.Name else nil
			return locateErrorInSource(storySource, props.errorMessage, moduleName, moduleFullName)
		end,
		{
			storySource,
			props.errorMessage,
			props.storyModule,
			moduleFullName,
		} :: { unknown }
	)

	local heading = props.title
		or (if props.storyModule then `Failed to load {props.storyModule.Name}` else "Failed to load story")

	local locationHint = if moduleFullName and located.firstLine
		then `{moduleFullName} (line {located.firstLine})`
		elseif moduleFullName then moduleFullName
		elseif located.firstLine then `Line {located.firstLine}`
		else nil

	local highlightedHint = formatHighlightedLinesHint(located.lines)
	local sourceHint = if highlightedHint and props.onOpenScript
		then `{highlightedHint} Click any line to open it in the Script Editor.`
		elseif highlightedHint then highlightedHint
		elseif props.onOpenScript then "Click any line to open it in the Script Editor."
		else nil

	local openScriptButtonText = if located.firstLine
		then `Open at Line {located.firstLine}`
		else "Open in Script Editor"

	return e(Foundation.ScrollView, {
		LayoutOrder = props.LayoutOrder,
		scroll = {
			ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromScale(1, 0),
		},
		layout = {
			FillDirection = Enum.FillDirection.Vertical,
		},
		tag = "size-full",
	}, {
		Content = e(Foundation.View, {
			tag = "size-full-0 auto-y col gap-xlarge padding-xlarge",
		}, {
			Header = e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y row gap-large align-y-center",
			}, {
				HeadingGroup = e(Foundation.View, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y shrink col gap-small",
				}, {
					TitleRow = e(Foundation.View, {
						LayoutOrder = 1,
						tag = "size-full-0 auto-y row gap-small align-y-center",
					}, {
						Icon = e(Foundation.Icon, {
							LayoutOrder = 1,
							name = IconName.TriangleExclamation,
							style = tokens.Color.ActionAlert.Foreground,
							size = IconSize.Small,
						}),

						Title = e(Foundation.Text, {
							LayoutOrder = 2,
							Text = heading,
							tag = "size-full-0 auto-y shrink content-emphasis text-heading-small text-align-x-left text-wrap",
						}),
					}),

					ModulePath = locationHint ~= nil and e(Foundation.Text, {
						LayoutOrder = 2,
						Text = locationHint,
						tag = "size-full-0 auto-y content-muted text-caption-medium text-align-x-left text-wrap",
					}),
				}),

				OpenInScriptEditor = props.onOpenScript ~= nil and e(Foundation.Button, {
					LayoutOrder = 2,
					text = openScriptButtonText,
					icon = IconName.Code,
					variant = ButtonVariant.Emphasis,
					size = InputSize.Small,
					testId = "open-story-script",
					onActivated = function()
						if props.onOpenScript then
							props.onOpenScript(located.firstLine)
						end
					end,
				}),
			}),

			ErrorCard = e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y bg-surface-100 radius-medium clip",
			}, {
				Accent = e("Frame", {
					Size = UDim2.new(0, 4, 1, 0),
					BackgroundColor3 = tokens.Color.ActionAlert.Foreground.Color3,
					BorderSizePixel = 0,
				}),

				Body = e(Foundation.View, {
					tag = "size-full-0 auto-y padding-y-large padding-right-large",
				}, {
					LeftInset = e("UIPadding", {
						PaddingLeft = UDim.new(0, 20),
					}),

					Summary = e(SelectableTextLabel, {
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Text = parsed.summary,
						TextColor3 = tokens.Color.ActionAlert.Foreground.Color3,
						TextSize = tokens.Typography.BodyMedium.FontSize,
						TextWrapped = true,
						Font = Enum.Font.RobotoMono,
						LineHeight = 1.35,
					}),
				}),
			}),

			SourceSection = storySource ~= nil and e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y col gap-medium",
			}, {
				Header = e(Foundation.View, {
					LayoutOrder = 1,
					tag = "size-full-0 auto-y col gap-xsmall",
				}, {
					Title = e(Foundation.Text, {
						LayoutOrder = 1,
						Text = props.sourceTitle or "Story Source",
						tag = "auto-xy content-emphasis text-heading-small text-align-x-left",
					}),

					Hint = sourceHint ~= nil and e(Foundation.Text, {
						LayoutOrder = 2,
						Text = sourceHint,
						tag = "size-full-0 auto-y content-muted text-caption-medium text-align-x-left text-wrap",
					}),
				}),

				SourceCode = e(CodeBlock, {
					layoutOrder = 2,
					source = storySource,
					highlightedLines = if located.firstLine then located.lines else nil,
					onLineActivated = props.onOpenScript,
				}),
			}),

			StackSection = parsed.stackTrace ~= nil and e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y col gap-medium",
			}, {
				Toggle = e(Foundation.Button, {
					LayoutOrder = 1,
					text = "View stack trace",
					icon = if isStackExpanded then IconName.ChevronSmallUp else IconName.ChevronSmallDown,
					variant = ButtonVariant.Utility,
					size = InputSize.Small,
					testId = "toggle-stack-trace",
					onActivated = function()
						setIsStackExpanded(function(expanded)
							return not expanded
						end)
					end,
				}),

				StackCard = isStackExpanded and e(Foundation.View, {
					LayoutOrder = 2,
					tag = "size-full-0 auto-y bg-surface-100 radius-medium padding-large",
				}, {
					StackText = e(SelectableTextLabel, {
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Text = parsed.stackTrace,
						TextColor3 = tokens.Color.Content.Muted.Color3,
						TextSize = tokens.Typography.BodySmall.FontSize,
						TextWrapped = true,
						Font = Enum.Font.RobotoMono,
						LineHeight = 1.3,
					}),
				}),
			}),
		}),
	})
end

return StoryError

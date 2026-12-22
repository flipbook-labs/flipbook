local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local CodeBlock = require("@root/Common/CodeBlock")
local SelectableTextLabel = require("@root/Common/SelectableTextLabel")
local locateErrorInSource = require("@root/Storybook/locateErrorInSource")
local nextLayoutOrder = require("@root/Common/nextLayoutOrder")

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

local function isStackFrameLine(line: string): boolean
	return line:match('^%s*%[string "') ~= nil
		or line:match("^%s*Stack Begin") ~= nil
		or line:match("^%s*Stack End") ~= nil
		or line:match(":%d+ function ") ~= nil
		or line:match("^%s*Script '") ~= nil
end

local function stripLocationPrefix(line: string): string
	local stripped = line:match('^%[string "[^"]+"%]:%d+:%s*(.+)$')
	if stripped then
		return stripped
	end

	local pathStripped = line:match("^[^%s:]+:%d+:%s*(.+)$")
	if pathStripped then
		return pathStripped
	end

	return line
end

local function splitErrorAndStack(errorMessage: string): (string, string?, number)
	local lines = errorMessage:split("\n")
	if #lines <= 1 then
		return stripLocationPrefix(errorMessage), nil, 0
	end

	for index = 2, #lines do
		if isStackFrameLine(lines[index]) then
			local summaryLines = table.clone(lines)
			for removeIndex = #summaryLines, index, -1 do
				table.remove(summaryLines, removeIndex)
			end
			summaryLines[1] = stripLocationPrefix(summaryLines[1])
			local summary = table.concat(summaryLines, "\n")
			local stackLines: { string } = {}
			for stackIndex = index, #lines do
				if lines[stackIndex] ~= "" then
					table.insert(stackLines, lines[stackIndex])
				end
			end
			local stack = if #stackLines > 0 then table.concat(stackLines, "\n") else nil
			return summary, stack, #stackLines
		end
	end

	lines[1] = stripLocationPrefix(lines[1])
	return table.concat(lines, "\n"), nil, 0
end

local function readModuleSource(module: ModuleScript?): string?
	if not module then
		return nil
	end

	local ok, source = pcall(function()
		return module.Source
	end)
	if ok and typeof(source) == "string" and source ~= "" then
		return source
	end
	return nil
end

local function readModuleFullName(module: ModuleScript?): string?
	if not module then
		return nil
	end

	local ok, fullName = pcall(function()
		return module:GetFullName()
	end)
	if ok and typeof(fullName) == "string" then
		return fullName
	end
	return nil
end

local function connectSourceChanged(module: ModuleScript?, callback: () -> ()): RBXScriptConnection?
	if not module then
		return nil
	end

	local ok, signal = pcall(function()
		return module:GetPropertyChangedSignal("Source")
	end)
	if not ok or not signal then
		return nil
	end

	return signal:Connect(callback)
end

local function StoryError(props: Props)
	local tokens = useTokens()
	local isStackExpanded, setIsStackExpanded = useState(false)

	useEffect(function()
		setIsStackExpanded(false)
	end, { props.errorMessage, props.storyModule } :: { unknown })

	local summary, stackTrace, stackLineCount = splitErrorAndStack(props.errorMessage)
	local sourceVersion, setSourceVersion = useState(0)

	useEffect(function()
		local conn = connectSourceChanged(props.storyModule, function()
			setSourceVersion(function(version)
				return version + 1
			end)
		end)

		return function()
			if conn then
				conn:Disconnect()
			end
		end
	end, { props.storyModule } :: { unknown })

	local storySource = useMemo(function()
		return readModuleSource(props.storyModule)
	end, { props.storyModule, props.errorMessage, sourceVersion } :: { unknown })

	local moduleFullName = useMemo(function()
		return readModuleFullName(props.storyModule)
	end, { props.storyModule } :: { unknown })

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

	local sourceHint = if located.firstLine and props.onOpenScript
		then `Line {located.firstLine} highlighted. Click any line to open it in the Script Editor.`
		elseif located.firstLine then `Line {located.firstLine} highlighted.`
		elseif props.onOpenScript then "Click any line to open it in the Script Editor."
		else nil

	local openScriptButtonText = if located.firstLine
		then `Open at Line {located.firstLine}`
		else "Open in Script Editor"

	local stackToggleText = if stackLineCount == 1
		then "Stack Trace (1 frame)"
		else `Stack Trace ({stackLineCount} frames)`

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
							size = IconSize.Medium,
						}),

						Title = e(Foundation.Text, {
							LayoutOrder = 2,
							Text = heading,
							tag = "size-full-0 auto-y shrink content-emphasis text-heading-medium text-align-x-left text-wrap",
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
					size = InputSize.Medium,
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
						Text = summary,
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
					highlightedLines = located.lines,
					onLineActivated = props.onOpenScript,
				}),
			}),

			StackSection = stackTrace ~= nil and e(Foundation.View, {
				LayoutOrder = nextLayoutOrder(),
				tag = "size-full-0 auto-y col gap-medium",
			}, {
				Toggle = e(Foundation.Button, {
					LayoutOrder = 1,
					text = stackToggleText,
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
						Text = stackTrace,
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

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local StepKind = require("@root/Enums/StepKind")
local StepStatus = require("@root/Enums/StepStatus")
local types = require("@root/types")

local e = React.createElement

type ActionArgs = types.ActionArgs
type CustomActionDefinition = types.CustomActionDefinition
type JourneyStep = types.JourneyStep
type StepStatus = types.StepStatus

export type Props = {
	step: JourneyStep?,
	status: StepStatus?,
	problem: string?,
	isLocked: boolean,
	availableActions: { CustomActionDefinition },
	onUpdateStep: (step: JourneyStep) -> (),
	onDeleteStep: (stepId: string) -> (),
	onPlayFromStep: (step: JourneyStep) -> (),
}

local function formatSelectorWarning(step: JourneyStep): string?
	if not step.target then
		return nil
	end
	if step.target.isAmbiguous then
		return "Ambiguous match on screen — refine selector or add a testId"
	end
	if not step.target.text and not step.target.placeholder and not step.target.image and not step.target.testId then
		return "Using fallback coordinates — add visible text or a testId for stability"
	end
	return nil
end

local function StepInspector(props: Props)
	if not props.step then
		return e(Foundation.View, {
			tag = "size-full bg-surface-200 padding-medium row align-y-center",
		}, {
			Empty = e(Foundation.Text, {
				tag = "auto-xy text-body-small content-muted",
				Text = "Select a marker on the timeline to inspect or edit its timestamp, selector, value, or action arguments.",
			}),
		})
	end

	local step = props.step :: JourneyStep

	local selector = step.target
	local selectorKind = if selector and selector.placeholder
		then "placeholder"
		elseif selector and selector.text then "text"
		elseif selector and selector.image then "image"
		elseif selector and selector.testId then "testId"
		else "text"
	local selectorValue = if selector
		then selector.placeholder or selector.text or selector.image or selector.testId or ""
		else ""
	local warningText = formatSelectorWarning(step)

	local actionItems = {}
	for _, action in props.availableActions do
		table.insert(actionItems, {
			id = action.name,
			text = action.label,
		})
	end

	local actionArgFields: { [string]: React.Node } = {}
	if step.kind == StepKind.Action and step.actionArgs then
		local keys: { string } = {}
		for key in step.actionArgs do
			table.insert(keys, key)
		end
		table.sort(keys)

		for index, key in keys do
			local currentValue = step.actionArgs[key]
			actionArgFields[`Arg_{key}`] = e(Foundation.TextInput, {
				label = key,
				text = `{currentValue}`,
				size = Foundation.Enums.InputSize.XSmall,
				width = UDim.new(0, 165),
				isDisabled = props.isLocked,
				onChanged = function(newText: string)
					local updated = table.clone(step)
					local nextArgs: ActionArgs = table.clone(step.actionArgs or {})
					nextArgs[key] = newText
					updated.actionArgs = nextArgs
					props.onUpdateStep(updated)
				end,
				LayoutOrder = index + 2,
			})
		end
	end

	return e(Foundation.View, {
		tag = "size-full bg-surface-200 padding-small col gap-small",
	}, {
		TopRow = e(Foundation.View, {
			tag = "size-full-0 auto-y row align-y-center gap-small",
			LayoutOrder = 1,
		}, {
			KindBadge = e(Foundation.Badge, {
				text = step.kind:upper(),
				variant = if props.status == StepStatus.Failed
					then Foundation.Enums.BadgeVariant.Alert
					elseif props.status == StepStatus.Passed then Foundation.Enums.BadgeVariant.Success
					else Foundation.Enums.BadgeVariant.Neutral,
				LayoutOrder = 1,
			}),

			Title = e(Foundation.Text, {
				tag = "auto-xy text-title-small",
				Text = step.label,
				LayoutOrder = 2,
			}),

			WarningBadge = if warningText
				then e(Foundation.Badge, {
					text = "FRAGILE SELECTOR",
					variant = Foundation.Enums.BadgeVariant.Warning,
					LayoutOrder = 3,
				})
				else nil,

			Spacer = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 1),
				LayoutOrder = 4,
			}, {
				Flex = e("UIFlexItem", {
					FlexMode = Enum.UIFlexMode.Grow,
				}),
			}),

			PlayFromHere = e(Foundation.Button, {
				text = "Play From Here",
				size = Foundation.Enums.ButtonSize.XSmall,
				variant = Foundation.Enums.ButtonVariant.Emphasis,
				isDisabled = props.isLocked,
				onActivated = function()
					props.onPlayFromStep(step)
				end,
				LayoutOrder = 5,
			}),

			Delete = e(Foundation.Button, {
				text = "Delete",
				size = Foundation.Enums.ButtonSize.XSmall,
				variant = Foundation.Enums.ButtonVariant.Alert,
				isDisabled = props.isLocked,
				onActivated = function()
					props.onDeleteStep(step.id)
				end,
				LayoutOrder = 6,
			}),
		}),

		FieldsRow = e(Foundation.View, {
			tag = "size-full-0 auto-y row align-y-center gap-medium",
			LayoutOrder = 2,
		}, {
			TimeField = e(Foundation.NumberInput, {
				label = "Time (s)",
				value = step.time,
				minimum = 0,
				maximum = 120,
				step = 0.1,
				precision = 2,
				scrubBehavior = Foundation.Enums.ScrubBehavior.On,
				size = Foundation.Enums.InputSize.XSmall,
				width = UDim.new(0, 120),
				isDisabled = props.isLocked,
				onChanged = function(newVal: number)
					local updated = table.clone(step)
					updated.time = newVal
					props.onUpdateStep(updated)
				end,
				LayoutOrder = 1,
			}),

			ActionPicker = if step.kind == StepKind.Action and #actionItems > 0
				then e(Foundation.Dropdown.Root, {
					label = "Action",
					size = Foundation.Enums.InputSize.XSmall,
					width = UDim.new(0, 180),
					value = step.actionName or actionItems[1].id,
					items = actionItems,
					isDisabled = props.isLocked,
					onItemChanged = function(id)
						local name = `{id}`
						local updated = table.clone(step)
						updated.actionName = name
						for _, action in props.availableActions do
							if action.name == name then
								updated.label = action.label
								updated.actionArgs = table.clone(action.defaultArgs)
								break
							end
						end
						props.onUpdateStep(updated)
					end,
					LayoutOrder = 2,
				})
				else nil,

			ActionArgs = if step.kind == StepKind.Action
				then e(Foundation.View, {
					tag = "auto-xy row align-y-center gap-small",
					LayoutOrder = 3,
				}, actionArgFields)
				else nil,

			SelectorField = if step.kind ~= StepKind.Action
				then e(Foundation.TextInput, {
					label = `Selector ({selectorKind})`,
					text = selectorValue,
					size = Foundation.Enums.InputSize.XSmall,
					width = UDim.new(0, 220),
					isDisabled = props.isLocked,
					onChanged = function(newText: string)
						local updated = table.clone(step)
						local nextTarget = table.clone(step.target or {})
						if selectorKind == "placeholder" then
							nextTarget.placeholder = newText
						elseif selectorKind == "image" then
							nextTarget.image = newText
						elseif selectorKind == "testId" then
							nextTarget.testId = newText
						else
							nextTarget.text = newText
						end
						nextTarget.isAmbiguous = nil
						updated.target = nextTarget
						updated.label = `{step.kind} "{newText}"`
						props.onUpdateStep(updated)
					end,
					LayoutOrder = 2,
				})
				else nil,

			ValueField = if step.kind == StepKind.Type
				then e(Foundation.TextInput, {
					label = "Text to type",
					text = step.value or "",
					size = Foundation.Enums.InputSize.XSmall,
					width = UDim.new(0, 210),
					isDisabled = props.isLocked,
					onChanged = function(newText: string)
						local updated = table.clone(step)
						updated.value = newText
						updated.label = `Type "{newText}"`
						props.onUpdateStep(updated)
					end,
					LayoutOrder = 3,
				})
				else nil,
		}),

		FeedbackLine = if props.problem or warningText
			then e(Foundation.Text, {
				tag = "auto-xy text-caption-medium",
				Text = props.problem or warningText or "",
				TextColor3 = if props.problem then Color3.fromRGB(242, 102, 102) else Color3.fromRGB(245, 190, 82),
				LayoutOrder = 3,
			})
			else nil,
	})
end

return StepInspector

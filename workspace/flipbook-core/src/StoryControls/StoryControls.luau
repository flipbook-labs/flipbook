local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local StoryControlRow = require("@root/StoryControls/StoryControlRow")
local useSortedControls = require("@root/StoryControls/useSortedControls")

local Divider = Foundation.Divider
local ScrollView = Foundation.ScrollView
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useMemo = React.useMemo

local CONTROLS_OVERSCROLL_HEIGHT = 96

-- This should probably get moved to Storyteller
local function resolveControlFromValue(controlValue: Storyteller.StoryControlValue): Storyteller.StoryControl
	if typeof(controlValue) == "string" then
		return Storyteller.createStringControl(controlValue)
	elseif typeof(controlValue) == "boolean" then
		return Storyteller.createBooleanControl(controlValue)
	elseif typeof(controlValue) == "number" then
		return Storyteller.createNumberControl(controlValue)
	elseif typeof(controlValue) == "Color3" then
		return Storyteller.createColorControl(controlValue)
	end
	return Storyteller.createStringControl(tostring(controlValue))
end

export type StoryControlsProps = {
	controlsSchema: Storyteller.StoryControlsSchema,
	hideTabs: boolean?,
} & Foundation.CommonProps

--[[
	NOTE(Paul): In the future, we'll want to store more than just
	controls here, we'll also want to have tabs for stuff like
	accessibility as well. I was planning to use the <Foundation.Tabs />
	component to show-off the Accessibility tab for future purposes,
	but turns out it doesn't work when in a `col` with a `shrink size-full`
	as it's sibling.
]]
local function StoryControls(props: StoryControlsProps)
	local sortedControls = useSortedControls(props.controlsSchema)
	local controlElements: { [string]: React.ReactNode } = {}

	local sortedControlNames = useMemo(function()
		local names: { string } = {}
		for name in props.controlsSchema do
			table.insert(names, name)
		end
		table.sort(names)
		return names
	end, { props.controlsSchema })

	for index, name in sortedControlNames do
		local control: (Storyteller.StoryControl | Storyteller.StoryControlValue)? = props.controlsSchema[name]

		if control == nil then
			continue
		end

		local resolvedControl: Storyteller.StoryControl
		if typeof(control) == "table" then
			resolvedControl = control
		else
			resolvedControl = resolveControlFromValue(control)
		end

		controlElements[name] = e(View, {
			LayoutOrder = index,
			tag = "auto-y col size-full-0",
		}, {
			Row = e(StoryControlRow, {
				controlName = name,
				control = resolvedControl,
				LayoutOrder = 1,
			}),

			Divider = index < #sortedControls and e(Divider, {
				LayoutOrder = 2,
			}),
		})
	end

	return e(View, {
		tag = "bg-surface-100 col size-full",
	}, {
		--[[
			`Foundation.Tabs` doesn't look to have a way to apply spacing around
			tab items when using FillBehavior.Fit. We'd use Fill but that looks
			quite bad with our single button. This wrapper adds some needed
			spacing, but ideally Foundation can handle this for us. When it can:
			remove this wrapper.
		]]
		TabsWrapper = not props.hideTabs and e(Foundation.View, {
			tag = "size-full-0 auto-y padding-x-medium gap-y-small",
		}, {
			Tabs = e(Foundation.Tabs, {
				tabs = {
					{
						id = "controls",
						text = "Controls",
						isDisabled = true,
					},
				},
				defaultActiveTabId = "controls",
				fillBehavior = Foundation.Enums.FillBehavior.Fit,
				LayoutOrder = 1,
			}),
		}),

		ScrollContent = e(ScrollView, {
			LayoutOrder = 2,
			scroll = {
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollingDirection = Enum.ScrollingDirection.Y,
			},
			layout = {
				FillDirection = Enum.FillDirection.Vertical,
			},
			tag = "col shrink size-full",
		}, {
			Header = e(View, {
				LayoutOrder = 0,
				tag = "auto-y col size-full-0",
			}, {
				Content = e(View, {
					LayoutOrder = 1,
					tag = "auto-y align-y-center gap-medium padding-medium row size-full-0",
				}, {
					Name = e(Text, {
						LayoutOrder = 1,
						Size = UDim2.fromScale(0.2, 0),
						Text = "Name",
						tag = "auto-y content-muted text-align-x-left text-title-medium",
					}),

					Control = e(Text, {
						LayoutOrder = 2,
						Text = "Control",
						tag = "auto-y content-muted fill text-align-x-left text-title-medium",
					}),
				}),

				Divider = e(Divider, {
					LayoutOrder = 2,
				}),
			}),

			Controls = e(React.Fragment, nil, controlElements),

			Overscroll = e("Frame", {
				LayoutOrder = #sortedControlNames + 1,
				Size = UDim2.new(1, 0, 0, CONTROLS_OVERSCROLL_HEIGHT),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Active = false,
				Interactable = false,
				Selectable = false,
			}),
		}),
	})
end

return React.memo(StoryControls)

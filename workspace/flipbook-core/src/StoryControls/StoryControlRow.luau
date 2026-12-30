local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local AchievementId = require("@root/Wayfinding/AchievementId")
local AchievementsStore = require("@root/Wayfinding/AchievementsStore")
local BooleanControl = require("@root/StoryControls/ControlElements/BooleanControl")
local CheckControl = require("@root/StoryControls/ControlElements/CheckControl")
local ColorControl = require("@root/StoryControls/ControlElements/ColorControl")
local DateControl = require("@root/StoryControls/ControlElements/DateControl")
local MultiSelectControl = require("@root/StoryControls/ControlElements/MultiSelectControl")
local NumberControl = require("@root/StoryControls/ControlElements/NumberControl")
local ObjectControl = require("@root/StoryControls/ControlElements/ObjectControl")
local RadioControl = require("@root/StoryControls/ControlElements/RadioControl")
local SelectControl = require("@root/StoryControls/ControlElements/SelectControl")
local SliderControl = require("@root/StoryControls/ControlElements/SliderControl")
local StoryControlsContext = require("@root/StoryControls/StoryControlsContext")
local StringControl = require("@root/StoryControls/ControlElements/StringControl")
local useStoryControlValue = require("@root/StoryControls/useStoryControlValue")

local ControlType = Storyteller.ControlType
type ControlType = Storyteller.ControlType

local e = React.createElement
local useCallback = React.useCallback

local useStoryControls = StoryControlsContext.useStoryControls

export type Props = {
	controlName: string,
	control: Storyteller.StoryControl,
	LayoutOrder: number?,
}

local function StoryControlRow(props: Props)
	local storyControls = useStoryControls()
	local shouldCoerceToNumber = props.control.type == ControlType.Number or props.control.type == ControlType.Slider

	-- Each control's onChanged takes its own value type, so no single type for
	-- newValue fits every control and also satisfies storyControls.setControl.
	-- lute-lint-ignore(no_any)
	local setControl = useCallback(function(newValue: any)
		if shouldCoerceToNumber then
			local newValueAsNumber = tonumber(newValue)

			if newValueAsNumber ~= nil then
				newValue = newValueAsNumber
			end
		end

		storyControls.setControl(props.controlName, newValue)
		AchievementsStore.get().markCompleted(AchievementId.ChangedControl)
	end, { props.controlName, shouldCoerceToNumber, storyControls } :: { unknown })

	local controlValue = useStoryControlValue(props.controlName)

	local controlElement: React.Node
	if props.control.type == ControlType.Boolean then
		controlElement = e(BooleanControl, {
			controlSchema = props.control :: Storyteller.BooleanControl,
			controlValue = controlValue :: boolean,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Number then
		controlElement = e(NumberControl, {
			controlSchema = props.control :: Storyteller.NumberControl,
			controlValue = controlValue :: number,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Object then
		controlElement = e(ObjectControl, {
			controlSchema = props.control :: Storyteller.ObjectControl,
			controlValue = controlValue :: Instance?,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.String then
		controlElement = e(StringControl, {
			controlSchema = props.control :: Storyteller.StringControl,
			controlValue = controlValue :: string,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Check then
		controlElement = e(CheckControl, {
			controlSchema = props.control :: Storyteller.CheckControl,
			controlValue = (controlValue :: { Storyteller.StoryControlValue }) or {},
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Color then
		controlElement = e(ColorControl, {
			controlSchema = props.control :: Storyteller.ColorControl,
			controlValue = controlValue :: Color3,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Date then
		controlElement = e(DateControl, {
			controlSchema = props.control :: Storyteller.DateControl,
			controlValue = controlValue :: DateTime,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.MultiSelect then
		controlElement = e(MultiSelectControl, {
			controlSchema = props.control :: Storyteller.MultiSelectControl,
			controlValue = (controlValue :: { Storyteller.StoryControlValue }) or {},
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Radio then
		controlElement = e(RadioControl, {
			controlSchema = props.control :: Storyteller.SelectControl,
			controlValue = controlValue :: Storyteller.StoryControlValue,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Select then
		controlElement = e(SelectControl, {
			controlSchema = props.control :: Storyteller.SelectControl,
			controlValue = controlValue :: Storyteller.StoryControlValue,
			onChanged = setControl,
		})
	elseif props.control.type == ControlType.Slider then
		controlElement = e(SliderControl, {
			controlSchema = props.control :: Storyteller.SliderControl,
			controlValue = controlValue :: number,
			onChanged = setControl,
		})
	end

	return e(Foundation.View, {
		LayoutOrder = props.LayoutOrder,
		tag = "auto-y col size-full-0",
	}, {
		Content = e(Foundation.View, {
			LayoutOrder = 1,
			tag = "align-y-center auto-y gap-medium padding-medium row size-full-0",
		}, {
			Title = e(Foundation.Text, {
				LayoutOrder = 1,
				Size = UDim2.fromScale(0.2, 0),
				Text = props.controlName,
				tag = "auto-y text-align-x-left text-label-medium",
			}),

			Option = e(Foundation.View, {
				LayoutOrder = 2,
				tag = "align-x-left auto-y fill row",
			}, {
				-- Keying by control schema identity ensures the option UI
				-- refreshes when switching between stories with equivalent
				-- control names.
				[`Option_{props.control}`] = controlElement,
			}),
		}),
	})
end

return StoryControlRow

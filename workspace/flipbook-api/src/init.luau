local ControlType = require("@root/ControlType")
local controls = require("@root/controls")
local types = require("@root/types")

export type ControlType = types.ControlType
export type StoryControlValue = types.StoryControlValue
export type BooleanControl = types.BooleanControl
export type StringControl = types.StringControl
export type NumberOptions = types.NumberOptions
export type NumberControl = types.NumberControl
export type SliderControl = types.SliderControl
export type ColorControl = types.ColorControl
export type DateControl = types.DateControl
export type ObjectControl = types.ObjectControl
export type SelectOptions<T = StoryControlValue> = types.SelectOptions<T>
export type SelectControl<T = StoryControlValue> = types.SelectControl<T>
export type RadioOptions<T = StoryControlValue> = types.RadioOptions<T>
export type RadioControl<T = StoryControlValue> = types.RadioControl<T>
export type MultiSelectOptions<T = StoryControlValue> = types.MultiSelectOptions<T>
export type MultiSelectControl<T = StoryControlValue> = types.MultiSelectControl<T>
export type CheckOptions<T = StoryControlValue> = types.CheckOptions<T>
export type CheckControl<T = StoryControlValue> = types.CheckControl<T>
export type StoryControl = types.StoryControl
export type StoryControlsSchema = types.StoryControlsSchema
export type StoryControls = types.StoryControls
export type StoryPackages = types.StoryPackages
export type StoryProps = types.StoryProps
export type JourneyAction = types.JourneyAction
export type JourneyContext = types.JourneyContext
export type JourneyPlayFn = types.JourneyPlayFn
export type JourneyConfig = types.JourneyConfig
export type Journey = types.Journey
export type StoryJourneys = types.StoryJourneys
export type Story<T = unknown> = types.Story<T>
export type Storybook = types.Storybook

local function story<T>(definition: types.Story<T>): types.Story<T>
	return definition
end

local function storybook(definition: types.Storybook): types.Storybook
	return definition
end

local function journey(definition: types.Journey): types.Journey
	return definition
end

return {
	ControlType = ControlType,

	boolean = controls.boolean,
	check = controls.check,
	color = controls.color,
	date = controls.date,
	journey = journey,
	multiSelect = controls.multiSelect,
	number = controls.number,
	object = controls.object,
	radio = controls.radio,
	select = controls.select,
	slider = controls.slider,
	story = story,
	storybook = storybook,
	string = controls.string,
}

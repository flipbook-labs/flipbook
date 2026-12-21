local ControlType = require("@self/ControlType")
local createBooleanControl = require("@self/controls/boolean")
local createCheckControl = require("@self/controls/check")
local createColorControl = require("@self/controls/color")
local createDateControl = require("@self/controls/date")
local createMultiSelectControl = require("@self/controls/multiSelect")
local createNumberControl = require("@self/controls/number")
local createObjectControl = require("@self/controls/object")
local createRadioControl = require("@self/controls/radio")
local createSelectControl = require("@self/controls/select")
local createSliderControl = require("@self/controls/slider")
local createStringControl = require("@self/controls/string")
local story = require("@self/story")
local storyGroup = require("@self/storyGroup")
local storybook = require("@self/storybook")
local types = require("@self/types")

export type ControlType = types.ControlType
export type StoryControlValue = types.StoryControlValue
export type BooleanControl = types.BooleanControl
export type StringControl = types.StringControl
export type NumberOptions = types.NumberOptions
export type NumberControl = types.NumberControl
export type SliderOptions = types.SliderOptions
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
export type ExtraStoryProps = types.ExtraStoryProps
export type StoryProps = types.StoryProps
export type Story<T = unknown> = types.Story<T>
export type StoryEntry<T = unknown> = types.StoryEntry<T>
export type StoryGroup<T = unknown> = types.StoryGroup<T>
export type StoryModule<T = unknown> = types.StoryModule<T>
export type Storybook = types.Storybook

return {
	ControlType = ControlType,

	boolean = createBooleanControl,
	check = createCheckControl,
	color = createColorControl,
	date = createDateControl,
	multiSelect = createMultiSelectControl,
	number = createNumberControl,
	object = createObjectControl,
	radio = createRadioControl,
	select = createSelectControl,
	slider = createSliderControl,
	string = createStringControl,

	story = story,
	storyGroup = storyGroup,
	storybook = storybook,
}

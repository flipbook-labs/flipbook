local ControlType = require("@self/ControlType")
local createBooleanControl = require("@self/controls/createBooleanControl")
local createCheckControl = require("@self/controls/createCheckControl")
local createColorControl = require("@self/controls/createColorControl")
local createDateControl = require("@self/controls/createDateControl")
local createMultiSelectControl = require("@self/controls/createMultiSelectControl")
local createNumberControl = require("@self/controls/createNumberControl")
local createObjectControl = require("@self/controls/createObjectControl")
local createRadioControl = require("@self/controls/createRadioControl")
local createSelectControl = require("@self/controls/createSelectControl")
local createSliderControl = require("@self/controls/createSliderControl")
local createStringControl = require("@self/controls/createStringControl")
local story = require("@self/story")
local storyGroup = require("@self/storyGroup")
local storybook = require("@self/storybook")
local types = require("@self/types")

--[[
	Export these two aliases so unparameterized references like `CheckControl`
	and `StoryProps` keep working for Wally consumers. `wally-package-types`,
	which generates Wally's type re-exports, strips a generic's default type
	argument unless that default type is also exported from the package root.
]]
export type DefaultListControlItem = types.DefaultListControlItem
export type DefaultStoryControls = types.DefaultStoryControls

export type ControlType = types.ControlType
export type StoryControlValue = types.StoryControlValue
export type StudioTheme = types.StudioTheme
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
export type SelectControl<T = DefaultListControlItem> = types.SelectControl<T>
export type RadioOptions<T = StoryControlValue> = types.RadioOptions<T>
export type RadioControl<T = DefaultListControlItem> = types.RadioControl<T>
export type MultiSelectOptions<T = StoryControlValue> = types.MultiSelectOptions<T>
export type MultiSelectControl<T = DefaultListControlItem> = types.MultiSelectControl<T>
export type CheckOptions<T = StoryControlValue> = types.CheckOptions<T>
export type CheckControl<T = DefaultListControlItem> = types.CheckControl<T>
export type StoryControl = types.StoryControl
export type StoryControlsSchema = types.StoryControlsSchema
export type StoryControls = types.StoryControls
export type StoryPackages = types.StoryPackages
export type ExtraStoryProps = types.ExtraStoryProps
export type StoryJourneys = types.StoryJourneys
export type DefaultStoryJourneys = types.DefaultStoryJourneys
export type StoryProps<Controls = DefaultStoryControls> = types.StoryProps<Controls>
export type Story<T = unknown, Controls = DefaultStoryControls> = types.Story<T, Controls>
export type StoryEntry<T = unknown, Controls = DefaultStoryControls> = types.StoryEntry<T, Controls>
export type StoryGroup<T = unknown, Controls = DefaultStoryControls> = types.StoryGroup<T, Controls>
export type StoryModule<T = unknown, Controls = DefaultStoryControls> = types.StoryModule<T, Controls>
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

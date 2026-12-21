local ControlType = require("@root/ControlType")
local types = require("@root/types")

type BooleanControl = types.BooleanControl
type CheckControl<T> = types.CheckControl<T>
type CheckOptions<T> = types.CheckOptions<T>
type ColorControl = types.ColorControl
type DateControl = types.DateControl
type MultiSelectControl<T> = types.MultiSelectControl<T>
type MultiSelectOptions<T> = types.MultiSelectOptions<T>
type NumberControl = types.NumberControl
type NumberOptions = types.NumberOptions
type ObjectControl = types.ObjectControl
type RadioControl<T> = types.RadioControl<T>
type RadioOptions<T> = types.RadioOptions<T>
type SelectControl<T> = types.SelectControl<T>
type SelectOptions<T> = types.SelectOptions<T>
type SliderControl = types.SliderControl
type StringControl = types.StringControl

local function validateNumberBounds(defaultValue: number?, range: NumberRange?)
	if defaultValue ~= nil and range ~= nil then
		if defaultValue < range.Min or defaultValue > range.Max then
			error(`default value "{defaultValue}" must be within range [{range.Min}, {range.Max}]`)
		end
	end
end

local function validateSingleDefault<T>(items: { T }, defaultValue: T?)
	if defaultValue ~= nil and table.find(items, defaultValue) == nil then
		error(`default value "{defaultValue}" was not found in items`)
	end
end

local function validateMultiDefault<T>(items: { T }, defaultValues: { T }?)
	if defaultValues ~= nil then
		for _, value in defaultValues do
			if table.find(items, value) == nil then
				error(`default value "{value}" was not found in items`)
			end
		end
	end
end

local function createBoolean(default: boolean?): BooleanControl
	return {
		type = ControlType.Boolean,
		default = default,
	}
end

local function createString(default: string?): StringControl
	return {
		type = ControlType.String,
		default = default,
	}
end

local function createNumber(default: number?, options: NumberOptions?): NumberControl
	local range = if options then options.range else nil
	local step = if options then options.step else nil
	validateNumberBounds(default, range)

	return {
		type = ControlType.Number,
		default = default,
		range = range,
		step = step,
	}
end

local function createSlider(default: number?, options: NumberOptions?): SliderControl
	local range = if options then options.range else nil
	local step = if options then options.step else nil
	validateNumberBounds(default, range)

	return {
		type = ControlType.Slider,
		default = default,
		range = range,
		step = step,
	}
end

local function createColor(default: Color3?): ColorControl
	return {
		type = ControlType.Color,
		default = default,
	}
end

local function createDate(default: DateTime?): DateControl
	return {
		type = ControlType.Date,
		default = default,
	}
end

local function createObject(default: Instance?): ObjectControl
	return {
		type = ControlType.Object,
		default = default,
	}
end

local function createSelect<T>(items: { T }, options: SelectOptions<T>?): SelectControl<T>
	validateSingleDefault(items, if options then options.default else nil)

	return {
		type = ControlType.Select,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

local function createRadio<T>(items: { T }, options: RadioOptions<T>?): RadioControl<T>
	validateSingleDefault(items, if options then options.default else nil)

	return {
		type = ControlType.Radio,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

local function createMultiSelect<T>(items: { T }, options: MultiSelectOptions<T>?): MultiSelectControl<T>
	validateMultiDefault(items, if options then options.default else nil)

	return {
		type = ControlType.MultiSelect,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

local function createCheck<T>(items: { T }, options: CheckOptions<T>?): CheckControl<T>
	validateMultiDefault(items, if options then options.default else nil)

	return {
		type = ControlType.Check,
		items = items,
		default = if options then options.default else nil,
		tostring = if options then options.tostring else nil,
		sort = if options then options.sort else nil,
	}
end

return {
	boolean = createBoolean,
	check = createCheck,
	color = createColor,
	date = createDate,
	multiSelect = createMultiSelect,
	number = createNumber,
	object = createObject,
	radio = createRadio,
	select = createSelect,
	slider = createSlider,
	string = createString,
}

local ControlType = require("@root/ControlType")

export type ControlType = ControlType.ControlType

export type StoryControlValue = boolean | number | string | Color3 | DateTime | EnumItem | Instance

export type BooleanControl = {
	type: "Boolean",
	default: boolean?,
}

export type StringControl = {
	type: "String",
	default: string?,
}

export type NumberOptions = {
	range: NumberRange?,
	step: number?,
}

export type NumberControl = {
	type: "Number",
	default: number?,
	range: NumberRange?,
	step: number?,
}

export type SliderControl = {
	type: "Slider",
	default: number?,
	range: NumberRange?,
	step: number?,
}

export type ColorControl = {
	type: "Color",
	default: Color3?,
}

export type DateControl = {
	type: "Date",
	default: DateTime?,
}

export type ObjectControl = {
	type: "Object",
	default: Instance?,
}

export type SelectOptions<T = StoryControlValue> = {
	default: T?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type SelectControl<T = StoryControlValue> = {
	type: "Select",
	items: { T },
	default: T?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type RadioOptions<T = StoryControlValue> = SelectOptions<T>

export type RadioControl<T = StoryControlValue> = {
	type: "Radio",
	items: { T },
	default: T?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type MultiSelectOptions<T = StoryControlValue> = {
	default: { T }?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type MultiSelectControl<T = StoryControlValue> = {
	type: "MultiSelect",
	items: { T },
	default: { T }?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type CheckOptions<T = StoryControlValue> = MultiSelectOptions<T>

export type CheckControl<T = StoryControlValue> = {
	type: "Check",
	items: { T },
	default: { T }?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type StoryControl =
	BooleanControl
	| StringControl
	| NumberControl
	| SliderControl
	| ColorControl
	| DateControl
	| ObjectControl
	| SelectControl<unknown>
	| RadioControl<unknown>
	| MultiSelectControl<unknown>
	| CheckControl<unknown>

export type StoryControlsSchema = {
	[string]: StoryControl | StoryControlValue,
}

export type StoryControls = {
	[string]: StoryControlValue | { StoryControlValue },
}

export type StoryPackages = {
	[string]: unknown,
}

-- Story props carry user-defined controls and framework props whose runtime
-- shapes vary per Story.
-- lute-lint-ignore(no_any)
export type StoryProps = {
	container: Instance,
	controls: { [string]: any },
	[string]: any,
}

-- Journey actions accept arbitrary caller-defined arguments and return values.
-- lute-lint-ignore(no_any)
export type JourneyAction = (...any) -> ...any

-- lute-lint-ignore(no_any)
export type JourneyContext = {
	query: (selector: string) -> { GuiObject },
	waitFor: (selector: string) -> GuiObject,
	waitForGone: (selector: string) -> (),
	click: (target: string | GuiObject) -> (),
	type: (target: string | GuiObject, text: string) -> (),
	press: (keyCode: Enum.KeyCode) -> (),
	clickText: (text: string, className: string?) -> (),
	typeInto: (placeholder: string, text: string) -> (),
	waitForText: (text: string, className: string?) -> GuiObject,
	waitForTextGone: (text: string, className: string?) -> (),
	hasText: (text: string, className: string?) -> boolean,
	expectVisible: (target: string | GuiObject) -> (),
	expectHidden: (selector: string) -> (),
	expectText: (text: string, className: string?) -> (),
	expectTextGone: (text: string, className: string?) -> (),
	wait: (seconds: number) -> (),
	settle: () -> (),
	setControl: (name: string, value: StoryControlValue | { StoryControlValue }) -> (),
	action: (name: string, ...any) -> ...any,
	step: (label: string, callback: () -> ()) -> (),
}

export type JourneyPlayFn = (j: JourneyContext) -> ()

-- Journey actions accept caller-defined signatures; `{ [string]: any }` lets
-- plain table literals pass Luau's invariant dictionary check while keeping
-- `play = function(j)` strictly typed with `JourneyContext`.
-- lute-lint-ignore(no_any)
export type JourneyConfig = {
	startTime: number?,
	actions: any,
	play: JourneyPlayFn,
}

export type Journey = JourneyConfig | JourneyPlayFn

export type StoryJourneys = {
	[string]: Journey,
}

-- `controls` accepts any mix of control descriptors and primitive values in a
-- plain table literal without requiring per-entry type casts.
-- lute-lint-ignore(no_any)
export type Story<T = unknown> = {
	story: T | ((props: StoryProps) -> T) | ((parent: GuiObject, props: StoryProps) -> () -> ()),
	controls: { [string]: any }?,
	journeys: StoryJourneys?,
	name: string?,
	packages: StoryPackages?,
	summary: string?,
	props: { [string]: unknown }?,
	react: unknown?,
	reactRoblox: unknown?,
}

export type Storybook = {
	storyRoots: { Instance },
	name: string?,
	packages: StoryPackages?,
	mapStory: ((story: unknown) -> (props: StoryProps) -> unknown)?,
	mapDefinition: ((story: unknown) -> unknown)?,
}

return {}

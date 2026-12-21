local ControlType = require("./ControlType")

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

export type SliderOptions = NumberOptions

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

--[[
	List controls carry invariant `items: { T }` tables and contravariant
	`tostring`/`sort` callbacks, so Luau's solver rejects `SelectControl<string>`
	where `SelectControl<unknown>` is expected. Parameterizing with `any` here
	lets authors mix typed list controls in one `controls` table without casts.
]]
-- lute-lint-ignore(no_any)
export type StoryControl =
	BooleanControl
	| StringControl
	| NumberControl
	| SliderControl
	| ColorControl
	| DateControl
	| ObjectControl
	| SelectControl<any>
	| RadioControl<any>
	| MultiSelectControl<any>
	| CheckControl<any>

export type StoryControlsSchema = {
	[string]: StoryControl | StoryControlValue,
}

export type StoryControls = {
	[string]: StoryControlValue | { StoryControlValue },
}

-- Luau's old solver rejects a table like `{ React = React }` where
-- `{ [string]: unknown }` is expected, so `packages` stays `{ [string]: any }`
-- to match Storyteller's `StoryPackages`.
-- lute-lint-ignore(no_any)
export type StoryPackages = {
	[string]: any,
}

-- Hosts forward arbitrary extra props to stories, and stories read them
-- directly without per-field casts.
-- lute-lint-ignore(no_any)
export type ExtraStoryProps = {
	[string]: any,
}

-- Stories read control values and framework props directly (such as
-- `props.controls.text`), so keeping the index type `any` avoids casts at
-- every read site.
-- lute-lint-ignore(no_any)
export type StoryProps = {
	container: Instance,
	controls: { [string]: any },
	[string]: any,
}

type MapStoryFn = (story: unknown) -> (props: StoryProps) -> unknown
type MapDefinitionFn = (story: unknown) -> unknown

--[[
	Luau's old solver infers an inline `controls = { ... }` literal as a closed
	table whose field types don't unify invariantly with `StoryControlsSchema`.
	Keeping `controls` as `{ [string]: any }?` on `Story` and `StoryGroup` lets
	`Flipbook.story({ controls = { ... } })` typecheck without per-entry casts,
	while standalone tables can still annotate with `StoryControlsSchema`.
]]
-- lute-lint-ignore(no_any)
export type Story<T = unknown> = {
	story: T | ((props: StoryProps) -> T) | ((target: GuiObject, props: StoryProps) -> () -> ()),

	id: string?,
	controls: { [string]: any }?,
	name: string?,
	packages: StoryPackages?,
	summary: string?,
	props: ExtraStoryProps?,
}

export type StoryEntry<T = unknown> = Story<T> | ((props: StoryProps) -> T)

-- lute-lint-ignore(no_any)
export type StoryGroup<T = unknown> = {
	stories: { StoryEntry<T> } | { [string]: StoryEntry<T> },

	name: string?,
	summary: string?,
	controls: { [string]: any }?,
	packages: StoryPackages?,
	props: ExtraStoryProps?,
}

export type StoryModule<T = unknown> = Story<T> | StoryGroup<T>

export type Storybook = {
	storyRoots: { Instance },

	name: string?,
	packages: StoryPackages?,
	mapStory: MapStoryFn?,
	mapDefinition: MapDefinitionFn?,
}

return {}

local ControlType = require("./ControlType")

export type ControlType = ControlType.ControlType

export type StoryControlValue = boolean | number | string | Color3 | DateTime | EnumItem | Instance

export type StudioTheme = "Light" | "Dark"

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

--[[
	List controls carry invariant `items: { T }` tables and contravariant
	`tostring`/`sort` callbacks, so Luau rejects `SelectControl<string>` where
	`SelectControl<StoryControlValue>` is expected. Defaulting `T` to `any`
	lets unparameterized `SelectControl`, `RadioControl`, `MultiSelectControl`,
	`CheckControl`, and `StoryControl` accept typed list controls without casts
	while `Flipbook.select({ "A", "B" })` still infers `SelectControl<string>`.
]]
-- lute-lint-ignore(no_any)
export type DefaultListControlItem = any

export type SelectOptions<T = StoryControlValue> = {
	default: T?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type SelectControl<T = DefaultListControlItem> = {
	type: "Select",
	items: { T },
	default: T?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type RadioOptions<T = StoryControlValue> = SelectOptions<T>

export type RadioControl<T = DefaultListControlItem> = {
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

export type MultiSelectControl<T = DefaultListControlItem> = {
	type: "MultiSelect",
	items: { T },
	default: { T }?,
	tostring: ((item: T) -> string)?,
	sort: ((itemA: T, itemB: T) -> boolean)?,
}

export type CheckOptions<T = StoryControlValue> = MultiSelectOptions<T>

export type CheckControl<T = DefaultListControlItem> = {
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
	| SelectControl
	| RadioControl
	| MultiSelectControl
	| CheckControl

export type StoryControlsSchema = {
	[string]: StoryControl | StoryControlValue,
}

export type StoryControls = {
	[string]: StoryControlValue | { StoryControlValue },
}

-- Luau's old solver rejects a table like `{ React = React }` where
-- `{ [string]: unknown }` is expected, so `packages` uses `any` to match
-- Storyteller's `StoryPackages`.
-- lute-lint-ignore(no_any)
export type StoryPackages = {
	[string]: any,
}

-- Hosts forward extra props to stories, and stories read them directly without
-- per-field casts.
-- lute-lint-ignore(no_any)
export type ExtraStoryProps = {
	[string]: any,
}

--[[
	Used as both the `controls` field type on `Story`/`StoryGroup` and the
	default `Controls` parameter on `StoryProps`. Luau's old solver infers an
	inline `controls = { ... }` table as closed, so its fields do not unify with
	`StoryControlsSchema`'s indexer, and stories read hydrated control values
	(such as `props.controls.text`) without casts. Standalone control tables can
	still annotate with `StoryControlsSchema`.
]]
-- lute-lint-ignore(no_any)
export type DefaultStoryControls = {
	[string]: any,
}

export type StoryJourneys = {
	[string]: unknown,
}

--[[
	Used for the `journeys` field on `Story` and `StoryGroup` because Luau's old
	solver infers an inline `journeys = { ... }` table as closed, which does not
	unify with `StoryJourneys`. Standalone journey tables can still annotate
	with `StoryJourneys`.
]]
-- lute-lint-ignore(no_any)
export type DefaultStoryJourneys = {
	[string]: any,
}

-- Stories read host-supplied extra props alongside `container`, `controls`,
-- `colorMode`, and `themeName` directly without per-field casts.
-- lute-lint-ignore(no_any)
export type StoryProps<Controls = DefaultStoryControls> = {
	container: Instance,
	controls: Controls,
	colorMode: StudioTheme?,
	themeName: StudioTheme?,
	[string]: any,
}

type MapStoryFn = (story: unknown) -> (props: StoryProps) -> unknown
type MapDefinitionFn = (story: unknown) -> unknown

export type Story<T = unknown, Controls = DefaultStoryControls> = {
	story: T
		| ((props: StoryProps<Controls>) -> T)
		| ((target: Instance, props: StoryProps<Controls>) -> (() -> ())?)
		| ((target: Instance, props: StoryProps<Controls>) -> ()),

	id: string?,
	controls: DefaultStoryControls?,
	name: string?,
	packages: StoryPackages?,
	summary: string?,
	props: ExtraStoryProps?,
	journeys: DefaultStoryJourneys?,
}

export type StoryEntry<T = unknown, Controls = DefaultStoryControls> =
	Story<T, Controls>
	| ((props: StoryProps<Controls>) -> T)

export type StoryGroup<T = unknown, Controls = DefaultStoryControls> = {
	stories: { StoryEntry<T, Controls> } | { [string]: StoryEntry<T, Controls> },

	name: string?,
	summary: string?,
	controls: DefaultStoryControls?,
	packages: StoryPackages?,
	props: ExtraStoryProps?,
	journeys: DefaultStoryJourneys?,
}

export type StoryModule<T = unknown, Controls = DefaultStoryControls> = Story<T, Controls> | StoryGroup<T, Controls>

export type Storybook = {
	storyRoots: { Instance },

	name: string?,
	packages: StoryPackages?,
	mapStory: MapStoryFn?,
	mapDefinition: MapDefinitionFn?,
}

return {}

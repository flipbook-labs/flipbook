---
aliases: [Controls]
linter-yaml-title-alias: Controls
---

# Controls

Stories can define controls that make it possible to quickly test out the behavior and variants of the UI you're working on.

Here's an example React component that we will build a Story around. The props it takes in will be configurable by the Story's controls.

```code-sample
workspace/code-samples/src/React/ReactButtonControls.luau
```

The Story creates the element and passes in controls through the `props` argument.

```code-sample
workspace/code-samples/src/React/ReactButtonControls.story.luau
```

Opening the `ReactButtonControls` Story in Flipbook will include an accompanying panel for configuring the controls.

<!-- capture {
  "asset": "assets/button-with-controls.png",
  "kind": "story",
  "story": "workspace/code-samples/src/React/ReactButtonControls.story.luau",
  "setup": ["open the story with the controls panel expanded"],
  "frame": "canvas+controls",
  "theme": "dark",
  "alt": "The ReactButtonControls story with its controls panel"
} -->

![The ReactButtonControls story with its controls panel](../assets/button-with-controls.png)

As Controls are modified, the Story updates with the new props. If the Story source reloads while it is open, the replacement Controls store stays connected to both the panel and the preview, so later changes do not require reopening the Story.

<!-- capture {
  "asset": "assets/button-with-controls-changed.png",
  "kind": "story",
  "story": "workspace/code-samples/src/React/ReactButtonControls.story.luau",
  "setup": ["change the text control to a new value", "toggle isDisabled on", "capture the re-rendered story"],
  "frame": "canvas+controls",
  "theme": "dark",
  "alt": "The same story re-rendered after changing its controls"
} -->

![The same story re-rendered after changing its controls](../assets/button-with-controls-changed.png)

Controls aren't specific to React. The same `controls` and `props.controls` pattern works with the function-based renderer and plain Roblox Instances:

```code-sample
workspace/code-samples/src/Default/ButtonWithControls.story.luau
```

## Simple Controls

The quickest way to declare a control is to give it a starting value. Flipbook infers the control from the value's type:

```lua
controls = {
	label = "Click Me", -- text input
	isDisabled = false, -- toggle
	count = 3, -- number input
}
```

## Richer Controls

When a control needs more than a starting value, such as a fixed set of options, a numeric range, or a color, use the constructor functions exported by the [Flipbook companion package](./typechecking.md#installing-the-flipbook-package). Each returns a plain control table that goes in the same `controls` table, so inferred and constructor-based controls can be mixed freely:

```lua
local Flipbook = require("@pkg/Flipbook")

controls = {
	label = "Click Me",
	size = Flipbook.slider(16, {
		range = NumberRange.new(8, 32),
		step = 1,
	}),
	weight = Flipbook.select({ "Light", "Regular", "Bold" }),
}
```

> [!tip]
> The `Flipbook` package has no runtime dependencies and also exports the helpers and types for [typechecking](./typechecking.md) your Stories.

## Control Types

<!-- capture {
  "asset": "assets/controls-panel-all-types.png",
  "kind": "story",
  "story": "workspace/code-samples/src/Controls/AllControls.story.luau",
  "setup": ["open the AllControls story", "expand the controls panel so every control row is visible"],
  "frame": "canvas+controls",
  "theme": "dark",
  "alt": "The controls panel showing one control of every type"
} -->

Every control accepts an optional `default`. The number and slider controls accept an options table (`{ range?, step? }`), and the list controls take an `items` array with an options table (`default`, a `tostring` label formatter, and `sort`). `Flipbook.color` also accepts hex strings (parsed with `Color3.fromHex`), and `Flipbook.date` accepts ISO-8601 strings (parsed with `DateTime.fromIsoDate`).

| Control     | Declaration                                                                  | Value                    |
| ----------- | ---------------------------------------------------------------------------- | ------------------------ |
| Boolean     | inferred from a `boolean`, or `Flipbook.boolean(default?)`                   | `boolean`                |
| String      | inferred from a `string`, or `Flipbook.string(default?)`                     | `string`                 |
| Number      | inferred from a `number`, or `Flipbook.number(default?, { range?, step? }?)` | `number`                 |
| Slider      | `Flipbook.slider(default?, { range?, step? }?)`                              | `number`                 |
| Select      | `Flipbook.select(items, options?)`                                           | one value from `items`   |
| Radio       | `Flipbook.radio(items, options?)`                                            | one value from `items`   |
| MultiSelect | `Flipbook.multiSelect(items, options?)`                                      | many values from `items` |
| Check       | `Flipbook.check(items, options?)`                                            | many values from `items` |
| Color       | `Flipbook.color(default?)` (`Color3` or hex string)                          | `Color3`                 |
| Date        | `Flipbook.date(default?)` (`DateTime` or ISO-8601 string)                    | `DateTime`               |
| Object      | `Flipbook.object(default?)`                                                  | `Instance`               |

A control's value is always a `boolean`, `number`, `string`, `Color3`, `DateTime`, `EnumItem`, or `Instance`, or an array of these for the multi-select controls.

## Migrating Existing Controls

Flipbook automatically migrates controls written in [UI Labs](https://github.com/PepeElToro41/ui-labs)' schema or an older Storyteller schema when it loads your Story, so controls authored for those keep working without changes. A dedicated [migration guide](./migration-guides/index.md) covers converting them to the native schema.

> [!seealso]
> [Writing Stories](./writing-stories.md) · [Typechecking](./typechecking.md) · [Story Format](../api/story-format.md)

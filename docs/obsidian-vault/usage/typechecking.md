---
aliases: [Typechecking]
linter-yaml-title-alias: Typechecking
---

# Typechecking

Stories and Storybooks are plain ModuleScripts, so by default a mistake in their shape (a missing `story` function or a misspelled field) only surfaces when Flipbook loads them. The `Flipbook` companion package (`flipbook-labs/flipbook`) exports Luau types and zero-cost helpers so your editor catches those mistakes as you write, with no runtime dependencies.

## Installing the Flipbook Package

### Wally

Add `Flipbook` to `wally.toml`:

```toml
[dependencies]
Flipbook = "flipbook-labs/flipbook@2.9.0"
```

After running `wally install`, require the package through your Wally packages alias, such as `@pkg/Flipbook` when `pkg` points at `./Packages`.

### Lute

Add `flipbook` to `pkg.luau` and run `lute pkg install --vendor`:

```lua
flipbook = {
	rev = "v2.9.0",
	sourceKind = "github",
	source = "https://github.com/flipbook-labs/flipbook",
	target = "workspace/flipbook-api",
},
```

Vendoring copies the package into `.lpm/` instead of creating `Packages/Flipbook.lua`, and its entry point lives at `src/init.luau`. Define an `lpm` alias in `.config.luau`:

```lua
return {
	luau = {
		aliases = {
			lpm = "./.lpm",
		},
	},
}
```

Then require the vendored package through `@lpm`:

```lua
local Flipbook = require("@lpm/flipbook@v2.9.0/src")

return Flipbook.story({
	summary = "A basic button",
	story = function()
		return Instance.new("TextButton")
	end,
})
```

## Typing Storybooks and Stories

The examples below assume Wally with a `pkg` alias pointing at `./Packages`. If you installed with Lute, replace `require("@pkg/Flipbook")` with the `@lpm` path shown above.

Define a Storybook with `Flipbook.storybook` (or annotate a table with `Flipbook.Storybook`):

```code-sample
workspace/code-samples/src/ReactStoryteller/React.storybook.luau
```

And a Story with `Flipbook.story` (or annotate a table with `Flipbook.Story<T>`, where `T` is the type your `story` function returns):

```code-sample
workspace/code-samples/src/ReactStoryteller/ReactButton.story.luau
```

With these helpers or annotations in place, Luau analysis (for example luau-lsp in your editor) flags a malformed Storybook or Story before you ever open it in Flipbook, such as a missing `story` function or a mistyped `storyRoots` field.

<!-- capture {
  "asset": "assets/typechecking-editor-error.png",
  "kind": "external",
  "setup": ["in an editor with luau-lsp, annotate a story with Flipbook.Story<Instance> and misspell the story property", "screenshot the reported type error"],
  "frame": "plugin-window",
  "theme": "dark",
  "alt": "An editor showing a type error on a malformed Story"
} -->

## Checking Control Shapes

`Flipbook.story` and `Flipbook.storyGroup` type their `controls` field as `Flipbook.DefaultStoryControls`, whose values are `any`, so inline control tables pass analysis without casts. That means an inline definition like `controls = { text = { type = "Bogus" } }` will not raise a type error on its own.

To have Luau check the shape of every control before opening the Story, annotate your controls table with `Flipbook.StoryControlsSchema` and pass it into `Flipbook.story`:

```code-sample
workspace/code-samples/src/CreatingStoriesTypechecking/ControlsSchemaTyped.luau
```

`Flipbook` also exports `Flipbook.storyGroup` for multi-story modules, `Flipbook.StoryProps` for the object passed to your story function, and the individual `*Control` types for annotating [controls](./controls.md).

> [!seealso]
> [Controls](./controls.md) · [Story Format](../api/story-format.md) · [Storybook Format](../api/storybook-format.md)

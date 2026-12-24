---
aliases: [Typechecking]
linter-yaml-title-alias: Typechecking
---

# Typechecking

Stories and Storybooks are plain ModuleScripts, so by default a mistake in their shape (a missing `story` function or a misspelled field) only surfaces when Flipbook loads them. The `Flipbook` companion package (`flipbook-labs/flipbook`) exports Luau types and zero-cost helpers so your editor catches those mistakes as you write, with no runtime dependencies.

## Installing the Flipbook Package

With Wally, add `Flipbook` to `wally.toml`:

```toml
[dependencies]
Flipbook = "flipbook-labs/flipbook@2.9.0"
```

With Lute, add it to `pkg.luau` and run `lute pkg install --vendor`:

```lua
flipbook = {
	rev = "v2.9.0",
	sourceKind = "github",
	source = "https://github.com/flipbook-labs/flipbook",
	target = "workspace/flipbook-api",
},
```

## Typing Storybooks and Stories

Define a Storybook with `Flipbook.storybook` (or annotate a table with `Flipbook.Storybook`):

```code-sample
workspace/code-samples/src/ReactStoryteller/React.storybook.luau
```

And a Story with `Flipbook.story` (or annotate a table with `Flipbook.Story<T>`, where `T` is the type your `story` function returns):

```code-sample
workspace/code-samples/src/ReactStoryteller/ReactButton.story.luau
```

With these helpers or annotations in place, Luau analysis (for example luau-lsp in your editor) flags a malformed Storybook or Story before you ever open it in Flipbook: a missing `story`, a mistyped `storyRoots`, or a control whose shape doesn't match.

<!-- capture {
  "asset": "assets/typechecking-editor-error.png",
  "kind": "external",
  "setup": ["in an editor with luau-lsp, annotate a story with Flipbook.Story<Instance> and misspell the story property", "screenshot the reported type error"],
  "frame": "plugin-window",
  "theme": "dark",
  "alt": "An editor showing a type error on a malformed Story"
} -->

`Flipbook` also exports `Flipbook.storyGroup` for multi-story modules, `Flipbook.StoryProps` for the object passed to your story function, and the control types (`Flipbook.StoryControlsSchema` and the individual `*Control` types) for annotating [controls](./controls.md).

> [!seealso]
> [Controls](./controls.md) · [Story Format](../api/story-format.md) · [Storybook Format](../api/storybook-format.md)

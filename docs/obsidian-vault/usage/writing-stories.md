---
aliases: [Writing Stories]
linter-yaml-title-alias: Writing Stories
---

# Writing Stories

Once you've [rendered your first Story](./getting-started.md), this guide covers the two file types in more detail and how to write Stories for your UI framework.

## Storybooks and Stories

A [Storybook](../concepts/storybook.md) is any ModuleScript with a `.storybook` extension. It acts as the topmost configuration for each collection of Stories in your project and defines a `storyRoots` array that tells Flipbook where to search for Stories.

A [Story](../concepts/story.md) is any ModuleScript with a `.story` extension, typically parented as a sibling to the UI component it renders. Stories are what you will be working with the most. The Storybook is what tells Flipbook how to find and render them.

See [Storybook Format](../api/storybook-format.md) and [Story Format](../api/story-format.md) for the full module APIs, including [what a story function can return](../api/story-format.md#what-the-story-function-can-return) with the default renderer: an Instance, or a cleanup function for when you manage the UI's lifecycle yourself.

## Using Frameworks

By default, Flipbook uses a function-based renderer with support for Roblox Instances to get you up and running. Simply returning an Instance allows Flipbook to manage the creation and destruction of that Instance so you don't leak memory while working.

Flipbook also has built-in support for UI libraries like [React](./frameworks/react.md) and [Fusion](./frameworks/fusion.md). The full list can be seen in [Frameworks](./frameworks/index.md).

You can tell Flipbook to use a particular UI library by passing in the `packages` object. Here's an example with React:

```code-sample
workspace/code-samples/src/React/ReactButtonExplicitPackages.story.luau
```

It can be tedious to supply the `packages` object in each Story module, which is why it is more common to add them globally in the Storybook so that all Stories can render with the UI library you use across your project.

The following example splits out the body of the story to a ReactButton component and offloads the definition of `packages` to the Storybook:

```code-sample
workspace/code-samples/src/React/ReactButton.luau
```

```code-sample
workspace/code-samples/src/React/ReactButton.story.luau
```

```code-sample
workspace/code-samples/src/React/React.storybook.luau
```

<!-- capture {
  "asset": "assets/writing-stories-first-render.png",
  "kind": "story",
  "story": "workspace/code-samples/src/React/ReactButton.story.luau",
  "setup": ["open the ReactButton story"],
  "frame": "canvas",
  "theme": "dark",
  "alt": "The ReactButton story rendered in the canvas"
} -->

> [!tip]
> Stories can individually override the global `packages` so if you need to use another UI library for a particular Story, you can do that.

> [!seealso]
> [SurfaceGui and BillboardGui](./surface-and-billboard-guis.md): examples for mounting 3D world-space GUIs onto parts
> [Controls](./controls.md) · [Story Format](../api/story-format.md) · [Story Props](../api/story-props.md)

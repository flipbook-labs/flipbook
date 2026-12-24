---
aliases: [SurfaceGui and BillboardGui]
linter-yaml-title-alias: SurfaceGui and BillboardGui
---

# SurfaceGui and BillboardGui

Flipbook renders 2D Stories inside its plugin canvas by default. To preview a `SurfaceGui` or `BillboardGui` on a 3D `BasePart`, create or reference a part in `Workspace`, set the GUI's `Adornee` to that part, and clean up any instances you placed in `Workspace` when the Story unmounts.

> [!tip]
> When parenting a `SurfaceGui` or `BillboardGui` to `props.container` instead of directly to the `Part`, enable **Preview in Viewport** in the [topbar](./the-flipbook-interface.md#the-topbar). Flipbook then mounts the Story inside a `ScreenGui` in `CoreGui`, which lets adorned `SurfaceGui` and `BillboardGui` instances render in the 3D viewport and receive pointer input.

## SurfaceGui

The following Story creates an anchored `Part` in `Workspace`, attaches a `SurfaceGui` to its front face with `Adornee`, and returns a [cleanup function](../api/story-format.md#what-the-story-function-can-return) that destroys both the `SurfaceGui` and the `Part` when Flipbook unmounts or reloads the Story. Enable **Preview in Viewport** to see the GUI on the part in Studio's 3D viewport.

```code-sample
workspace/code-samples/src/Default/SurfaceGui.story.luau
```

If your `SurfaceGui` does not need pointer input, you can also set `surfaceGui.Parent = part` so it renders in the 3D viewport without enabling **Preview in Viewport**.

## BillboardGui

A `BillboardGui` can be parented directly to the `Part` it adorns so it renders above the part in the 3D viewport right away. Returning a cleanup function that destroys the `Part` also destroys the `BillboardGui` inside it, keeping `Workspace` clean across hot reloads.

```code-sample
workspace/code-samples/src/Default/BillboardGui.story.luau
```

## Using React

With React, create the target `Part` inside `React.useEffect`, destroy it in the effect cleanup, and mount the `SurfaceGui` (or `BillboardGui`) onto the part with `ReactRoblox.createPortal`.

```code-sample
workspace/code-samples/src/React/ReactSurfaceGui.story.luau
```

For an interactive React `SurfaceGui`, pass `props.container` as the portal target instead of `part` (keeping `Adornee = part`) and enable **Preview in Viewport** in the topbar.

> [!seealso]
> [Writing Stories](./writing-stories.md): Storybooks, Stories, and framework setup
> [Story Format](../api/story-format.md) · [Story Props](../api/story-props.md) · [The Flipbook Interface](./the-flipbook-interface.md)

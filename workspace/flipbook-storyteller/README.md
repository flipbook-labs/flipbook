# FlipbookStoryteller

FlipbookStoryteller holds Flipbook's reactive adapters around Storyteller: the story controls store, story root watching, and storybook discovery reconciliation.

Built for the Flipbook workspace.

## Use

```luau
local FlipbookStoryteller = require("@workspace/flipbook-storyteller/src")

local controlsStore = FlipbookStoryteller.createStoryControlsStore(story.controls)
controlsStore.setControl("label", "Submit")
```

## Exports

- `createStoryControlsStore(schema)`: manages per-control Charm signals and computes hydrated control values with `Storyteller.hydrateControls`.
- `createStorybookDiscoveryReconciler(callbacks)`: diffs available storybooks, unavailable storybooks, and orphaned stories and manages root watchers as storybooks appear, update, or disappear.
- `watchStoryRoots(storybook, onChange)`: watches a storybook's `storyRoots` for module additions, removals, and renames, coalescing bursts with `task.defer`.
- `parseControlValues(schema, controls)`: validates untrusted control payloads against a Storyteller controls schema.
- `parseStoryError(errorMessage)`: splits Storyteller and ModuleLoader error messages into a summary without internal location prefixes and an optional stack trace.
- `createLoadedStorybook()`: creates a default empty `LoadedStorybook` for orphaned stories and tests.

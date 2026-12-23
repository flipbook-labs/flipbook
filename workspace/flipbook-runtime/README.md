# FlipbookRuntime

FlipbookRuntime manages host lifecycles, plugin abstraction, build metadata, launch data parsing, and runtime embedding for Flipbook. It runs without depending on Flipbook's UI layer by accepting a `createApp` callback from the caller.

Built for the Flipbook workspace.

## Use

```luau
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

local buildInfo = FlipbookRuntime.getBuildInfo()
local host = FlipbookRuntime.createFlipbookPlugin(plugin, widget, {
	createApp = createFlipbookApp,
	telemetry = telemetry,
	button = button,
})
```

## Exports

- `createFlipbookPlugin(plugin, widget, options)`: wires a Studio dock widget, toolbar button, agent gateway, and session telemetry around an app factory.
- `createEmbeddedFlipbookApp(screenGui, launchData, options)`: mounts an app inside a parented `ScreenGui` and publishes the embedded agent gateway.
- `embedFlipbookRuntime(target)`: clones the active Flipbook build into `target` and tags it with `FLIPBOOK_RUNTIME_TAG`.
- `parseLaunchData(launchData)`: decodes JSON launch data into `{ search, story }`.
- `getBuildInfo()`, `getLogConfig()`, `getLocalUserId()`, `BuildChannel`, and `BuildTarget`: read injected build globals and host identity.
- `AppMode`, `defaultPlugin`, `FLIPBOOK_RUNTIME_TAG`, and `Pluginlike`: shared host constants, stubs, and types.

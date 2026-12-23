# FlipbookCore

FlipbookCore is the main React application layer for Flipbook. It renders the story browser, preview viewport, controls panel, navigation, logs, settings, and dialogs, and binds the entry points that Studio plugins and embedded experiences call.

Built for the Flipbook workspace and bundled as the `FlipbookCore` Rotriever package.

## Use

```luau
local FlipbookCore = require("@workspace/flipbook-core/src")

local flipbookPlugin = FlipbookCore.createFlipbookPlugin(plugin, widget, button)
plugin.Unloading:Connect(flipbookPlugin.destroy)
```

## Entry points

- `createFlipbookPlugin(plugin, widget, button)`: mounts Flipbook in a Studio dock widget and wires plugin telemetry and the agent gateway.
- `createEmbeddedFlipbookApp(screenGui, launchData)`: mounts Flipbook inside an experience `ScreenGui`.
- `parseLaunchData(launchData)`: parses JSON launch data forwarded to an embedded client.
- `FLIPBOOK_LOGO`: asset ID for the Flipbook toolbar icon.

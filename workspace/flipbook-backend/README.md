# FlipbookBackend

FlipbookBackend owns Flipbook's HTTP transport, feedback submission, telemetry client wiring, and `_G` build metadata helpers. It isolates backend URLs and build-time globals from the UI layer.

Built for the Flipbook workspace.

## Use

```luau
local FlipbookBackend = require("@workspace/flipbook-backend/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

local buildInfo = FlipbookBackend.getBuildInfo()
local telemetry = FlipbookBackend.createTelemetry(FlipbookRuntime.AppMode.PluginWidget, plugin)
```

## Exports

- `requestAsync(url, options)`: sends HTTP requests through `HttpService:RequestAsync` and encodes table bodies as JSON.
- `postFeedbackAsync(title, body, options)`: submits feedback with build metadata and the local user ID.
- `createTelemetry(mode, plugin, options)`: builds a consent-gated telemetry client wired to plugin storage and the telemetry endpoint.
- `getBuildInfo()` and `getLogConfig()`: read injected build and logging globals.
- `getLocalUserId()`: resolves the active Studio or LocalPlayer user ID.
- `BuildChannel` and `BuildTarget`: frozen enums for build metadata comparisons.

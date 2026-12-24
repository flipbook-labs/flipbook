# FlipbookHttp

FlipbookHttp owns Flipbook's HTTP transport, feedback submission, and telemetry transport wiring. It isolates outbound network requests and backend endpoint URLs from the UI layer.

Built for the Flipbook workspace.

## Use

```luau
local FlipbookHttp = require("@workspace/flipbook-http/src")
local FlipbookRuntime = require("@workspace/flipbook-runtime/src")

local telemetry = FlipbookHttp.createTelemetry(FlipbookRuntime.AppMode.PluginWidget, plugin)
```

## Exports

- `requestAsync(url, options)`: sends HTTP requests through `HttpService:RequestAsync` and encodes table bodies as JSON.
- `postFeedbackAsync(title, body, options)`: submits feedback with build metadata and the local user ID.
- `createTelemetry(mode, plugin, options)`: builds a consent-gated telemetry client wired to plugin storage and the telemetry endpoint.

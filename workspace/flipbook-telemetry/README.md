# FlipbookTelemetry

FlipbookTelemetry implements Flipbook's consent-gated telemetry client and event protocol types. Events are only dispatched to the configured transport when consent is `Granted`, using a generated anonymous identifier that is cleared when consent is revoked.

Built for the Flipbook workspace.

## Use

```luau
local Telemetry = require("@workspace/flipbook-telemetry/src")

local client = Telemetry.create({
	context = {
		buildVersion = "2.8.0",
		buildChannel = "production",
		buildHash = "abcdef0",
	},
	transport = sendEnvelope,
})

client.capture({ eventName = "AppOpened" })
```

## Exports

- `create(options)`: creates a `TelemetryClient` with Charm-backed consent state, optional persistent storage, legacy opt-out migration, and a transport callback.
- `ConsentState`: frozen enum (`Unknown`, `Granted`, `Denied`).
- Event and envelope types (`TelemetryEvent`, `TelemetryEnvelope`, `TelemetryClient`, `TelemetryOptions`).

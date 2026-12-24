# FlipbookAgents

FlipbookAgents exposes Flipbook's semantic actions to external agents through `AgentGateway`. It manages the agent controller lifecycle, action handlers, and both Studio and embedded gateway bindings.

Built for the Flipbook workspace.

## Use

```luau
local FlipbookAgents = require("@workspace/flipbook-agents/src")

local controller = FlipbookAgents.createAgentController(widget)
local cleanup = FlipbookAgents.createAgentGateway(controller)
```

## Exports

- `createAgentController(root)`: coordinates registered app and story adapters and dispatches semantic actions such as `listStories`, `openStory`, `getControls`, and `setControls`.
- `createAgentGateway(controller)`: publishes the Studio plugin gateway under `CoreGui`.
- `createEmbeddedAgentGateway(controller, parent)`: publishes the gateway beside an embedded experience `ScreenGui`.

---
name: use-studio-mcp
description: "Drive a local Flipbook build through the Studio MCP and the FlipbookAgentGateway actions, including screenshots of the plugin's widget and input to it. Use when: verifying Stories in Studio, changing gateway actions, or capturing visual evidence of Flipbook UI."
---

# Use Studio MCP for Flipbook

Build Flipbook, open the generated Storybook experience in Studio, drive it through the gateway, and capture its widget for visual checks. For the protocol, polling, and connection errors, read the shared `agent-gateway/use-agent-gateway` skill.

## When not to use

Use [`dev-env`](../dev-env/SKILL.md) for headless checks, and for overlaying local Storyteller or ModuleLoader changes first.

## Build and connect

```bash
lute run build plugin --channel dev --clean
lute run build storybook --channel dev --clean
```

Call `list_roblox_studios` before opening a place so you know which Studio instances were already running. Open the generated Storybook experience in one new Studio instance, find its id in `list_roblox_studios`, and pass it as `studio_id` on every call, using the Edit data model for gateway calls. Reuse that instance for the session, then close only the instance you opened and check `list_roblox_studios` again when you finish, so repeated runs don't leave extra Studio processes consuming memory. The repository registers Studio MCP as `Roblox_Studio` in `.mcp.json`.

The plugin build writes to the Studio Plugins folder that every checkout shares, so another checkout's build can replace yours mid-session. Before trusting a result, check that the widget under `PluginGuiService` is named `Flipbook [<sha>]` with the commit you built. If you switch builds to capture a before and after pair from `main`, rebuild your branch's plugin before finishing so the shared Plugins folder is back on your work.

If Studio MCP reports `Not connected to the WS host`, ask the user to enable Studio MCP in the open Studio session. If they can't or would rather not, skip the Studio checks and say in the PR which ones didn't run. Selecting the instance again does not repair that connection.

## Drive Flipbook

Find the gateway named `FlipbookAgentGateway` and follow the protocol in the shared `agent-gateway/use-agent-gateway` skill. The plugin puts it in `CoreGui` in the Edit data model. Embedded Flipbook puts one in `LocalPlayer.PlayerGui` in the Client data model during Play mode, with the discovery, navigation, and control actions only. If neither is there, the build you're running predates the gateway, so use the [embedded Play-mode workflow](#input-checks) for navigation as well as capture.

Call `list` first, then use this order:

1. Call `openWidget`.
2. Call `embedFlipbook` before Play mode if you're checking embedded Flipbook. Screenshots and input work on the plugin's own widget without it.
3. Poll `listStorybooks` until the target Storybook appears.
4. Call `listStories` with that Storybook path.
5. Call `openStory` with the Story and Storybook paths.
6. Poll `getCurrentStory` until the path matches and `isMounted` is true.
7. Poll `getControls` until the expected control appears.
8. Call `setControls`, then confirm with `getControls`.

Take every path from gateway results.

Control values are Luau values. Pass `Color3.new(1, 0, 0)` or `Enum.Font.BuilderSans` straight to `setControls`. To read them, return the `getControls` response from `execute_luau` as it is. `HttpService:JSONEncode` turns these types into `null`.

## Visual and input checks

Check the plugin's own widget, in Edit mode. To save a capture to a file and attach it to a pull request, follow [`story-screenshots`](../story-screenshots/SKILL.md).

1. Call `openWidget`, then `list_plugin_guis`. It lists only the widgets that are open. Take the `plugin_gui_id` that names your commit, such as `edit_user_Flipbook.rbxm_Flipbook [<sha>]`.
2. Capture the widget with `capture_plugin_gui` and that id. `screen_capture` only sees the viewport, so it never shows the widget.
3. If no gateway action covers an interaction, pass the same `plugin_gui_id` to `user_mouse_input` or `user_keyboard_input`, with `datamodel_type = "Edit"`. If the same fallback keeps recurring, add a gateway action for it.

### Over the viewport

`openViewport` moves the running app out of its widget and into `StarterGui.FlipbookViewport`, over the Edit-mode viewport. The open Story and its control values stay as they were. Use it to check how Flipbook looks over the experience, and capture it with `screen_capture`. Call `openWidget` to move it back.

### Embedded Flipbook

Embed Flipbook and playtest when the change is to embedded Flipbook itself. There, Stories have no script source to read and no Script Editor to open, so those parts of the UI are missing.

1. Call `embedFlipbook`. It returns the `path` it embedded into. The `parent` param defaults to `ReplicatedStorage`. With no gateway, embed the runtime as described in [Embedding without the gateway](#embedding-without-the-gateway).
2. Start Play mode with `start_stop_play`, then poll `get_studio_state` until the Client data model appears.
3. Find the embedded UI under `LocalPlayer.PlayerGui.Flipbook` in the Client data model and wait for the target Story or control to appear. A blank or loading capture is not evidence.
4. Capture with `screen_capture` and `datamodel_type = "Client"`.
5. For input, use `user_mouse_input` or `user_keyboard_input` against a Client instance path you discovered.
6. Check Client console output when the UI does not mount or react.
7. Stop Play mode when you finish.

Embedding changes the open place. Do not pass `overwrite = true`, which replaces an existing embedded runtime, and do not save the place without the user's permission.

## Embedding without the gateway

The embedded runtime is the dev build placed under `ReplicatedStorage.Flipbook`. Its starter scripts mount the UI when Play mode starts. Without the gateway, there are two ways to get the runtime into a place.

The first needs no one at the keyboard. Build a place from a Rojo project that maps `ReplicatedStorage.Flipbook` to `build/dev/roblox` and sets `"emitLegacyScripts": false`, then open that place in Studio. The root `default.project.json` has the right tree, but by default Rojo emits a legacy `LocalScript` and `Script`, and those never run from `ReplicatedStorage`. If a place already has legacy starter scripts, replace each one with a `Script` whose `RunContext` is `Client` or `Server`.

The second is Flipbook's **Embed into experience** dialog, which a person has to click. It copies the installed plugin, not your checkout. Confirm the widget's commit before embedding.

## Driving the UI with input

These behaviors were observed with the built-in Studio MCP server. Re-check them when input stops landing.

- `user_mouse_input` coordinates are in GUI space, matching `AbsolutePosition`. Read the target's `AbsolutePosition` and `AbsoluteSize` with `execute_luau`, and click its center. The plugin's widget is under `PluginGuiService` in the Edit data model, and the embedded UI is in the Client data model. Don't read points off a `screen_capture`, because it includes the top-bar inset and they land lower than intended.
- `mouseButtonClick` does not activate Foundation buttons. Send `mouseButtonDown`, wait about 80 ms, then send `mouseButtonUp`.
- The first press after a long move sometimes only hovers. Read the state back after every press, and press once more if nothing changed.
- A fresh profile opens the telemetry consent dialog first. Close it with its close affordance. **Done** would submit the checked consent box.
- Play-mode captures show the embedded UI as rendered. If a capture comes back as a solid color, stop and report it rather than using it as evidence.

## Re-verify

**Re-verify these claims when this skill next loads.** Run these from the repo root. A command that fails or prints nothing means the skill needs updating:

```sh
git grep -n -E "listStorybooks|openStory|setControls|getCurrentStory" -- workspace/flipbook-agents/src
git grep -n -E "embedFlipbook|openViewport" -- workspace/flipbook-agents/src
git grep -n FlipbookAgentGateway -- workspace
# The root project embeds the dev build under ReplicatedStorage.Flipbook.
grep -n '"Flipbook"' default.project.json
# The embedded client mounts a ScreenGui named Flipbook.
git grep -n 'screenGui.Name = "Flipbook"' -- src/EmbeddedClientStarterScript.client.luau
```

The plugin wires in its gateway with `createAgentGateway` in `workspace/flipbook-core/src/Plugin/createFlipbookPlugin.luau`, and the embedded app with `createEmbeddedAgentGateway` in `workspace/flipbook-core/src/Embedding/createEmbeddedFlipbookApp.luau`.

---
aliases: [Architecture]
linter-yaml-title-alias: Architecture
---

# Architecture

A map of the codebase and the build pipeline that turns it into a distributable Roblox plugin.

## Source Layout

```
flipbook/
  src/                     # Thin plugin and embedded-runtime bootstraps
  workspace/
    flipbook-core/         # React app, story browser, navigation, and settings views
    flipbook-agents/       # AgentGateway actions, controller, and protocol types
    flipbook-http/         # HTTP transport, feedback, and telemetry transport wiring
    flipbook-runtime/      # Host bootstraps, Pluginlike, build metadata, launch data, runtime cloning
    flipbook-storage/      # Plugin settings persistence, DataModel path helpers, and safe service lookup
    flipbook-storyteller/  # Storyteller adapters: controls store, root watching, control and error parsing
    flipbook-telemetry/    # Consent-gated telemetry client and event protocol types
    flipbook-journeys/     # Story Journeys runner, playback controller, virtual cursor, and .journey specs
    test-runner/           # Jest runner
    example/               # Dogfood Stories and components
    code-samples/          # Source-backed documentation examples
    flipbook-next/         # Experimental next-generation package
    template/              # Workspace-member scaffold
  docs/
    obsidian-vault/        # Documentation source
    site/                  # Docusaurus renderer
    code-samples/          # Shared code-sample extraction tools
  .lute/                   # Build, test, lint, analysis, and install tasks
  project.luau             # Shared repository paths and build configuration
  sourcemap.project.json   # Rojo source map input
  pkg.luau                 # Lute dependencies and AgentSkills pin
  wally.toml               # Roblox runtime dependencies and version mirror
  rokit.toml               # Pinned command-line tools
```

Most application code lives in `workspace/flipbook-core/src/`. The root `src/` directory contains the bootstraps that create the plugin or start the embedded runtime. Source uses string requires such as `require("@workspace/flipbook-core/src")` and `require("@repo/project")`. The build rewrites them into Roblox requires before Rojo packages the result.

## Build pipeline

```
src/ + workspace/ (Luau, string requires)
  │
  ▼
copy into build/<channel>/<target>/
  │
  ▼
CodeQuality code mods
  │  convertRequire: rewrites string requires → instance requires
  │  injectGlobalValue: fills in BUILD_VERSION, BUILD_CHANNEL, etc. (project.luau's BUILD_GLOBALS)
  │  cleanup mods: remove the branches those values make unreachable
  │
  ▼
build/<channel>/<target>/   (Luau, instance requires)
  │
  ▼
Rojo
  │  packages the transformed source into a .rbxm or syncs to Studio
  │
  ▼
Flipbook.rbxm  /  Studio plugins folder
```

The whole pipeline is driven by `lute run build`. Lute is a Luau task runner; build scripts live in `.lute/`, and `.lute/lib/build-system/runCodeModsAsync.luau` is where the code mods run.

**Why rewrite requires?** Roblox requires instance paths such as `require(script.Parent.Foo)`. [CodeQuality](https://github.com/flipbook-labs/code-quality)'s code mods resolve each string require through the nearest `.config.luau` or `.luaurc` and a Rojo sourcemap, so application code and Lute scripts can use the same aliases. A require it can't resolve fails the build.

**Channels**: `dev` keeps test files, Storybooks, and Stories in the build. `beta` and `prod` prune development-only workspace members and files. Pass the channel to `lute run build plugin --channel <channel>`.

**Targets**: the default `roblox` target builds the plugin. The `rotriever` target builds the `flipbook-core` package used by internal consumers. `lute run build storybook` produces the preview place consumed by the Storybook deployment workflow.

**Watch mode**: `lute run build plugin --channel dev --watch` recompiles changed source and reloads the plugin in Studio. Studio must have Plugin Debugging Enabled.

## Agent Runtime

`workspace/flipbook-agents` provides the AgentGateway boundary separately from `flipbook-core`. Its controller receives application and mounted-Story adapters, then exposes actions for opening the widget, moving Flipbook into the Edit-mode viewport, embedding Flipbook, listing Storybooks and Stories, opening a Story, reading the current Story, and getting or setting Controls.

The controller only exposes operations backed by the currently registered adapters. For example, `setControls` requires the selected Story view to be mounted. Keeping this layer separate lets plugin and embedded surfaces share the protocol without putting Studio objects into the action definitions.

## Testing

Tests are in `.spec.luau` files colocated with source modules, using Roblox's Jest port.

Run the local repository checks before opening a pull request:

```sh
lute run check
```

This command validates the change entry, runs formatting and static analysis, and produces a clean development plugin build. CI runs the unit tests in Roblox's cloud. [Onboarding](./onboarding.md) covers running them locally.

The strict workflow builds the test place from pull-request code on a secretless runner. A protected runner then executes that artifact against Roblox after environment approval.

> [!TIP]
> The CI `analyze` job runs luau-lsp type checking (`lute run analyze`) and CodeQuality linting (`lute run lint`) on every PR. Run them locally before opening a PR to catch type errors early.

## CI

| Job             | When                    | What it does                                                           |
| --------------- | ----------------------- | ---------------------------------------------------------------------- |
| `changelog`     | every PR                | Requires a valid Changewrite entry                                     |
| `build-plugin`  | every PR / push to main | Builds and uploads `dev`, `beta`, and `prod` plugin models             |
| `build-package` | every PR / push to main | Builds `flipbook-core` for Rotriever in all three channels             |
| `analyze`       | every PR / push to main | Runs `lute run check`, including lint, analysis, and a clean dev build |
| `strict`        | protected workflow      | Runs Roblox tests and deploys the smoketest plugin from built inputs   |

The release workflow builds `Flipbook.rbxm` and lets Changewrite open or update the next publish pull request. Publishing that generated release triggers the Creator Store deployment. Pushes to `main` also publish the beta build.

> [!seealso]
> [Onboarding](./onboarding.md): First-time setup and build commands
> [Releases and Rollbacks](./creating-releases.md): Cutting releases and rolling back bad ones
> [Module Loader](../engineering/module-loader.md): How require bypassing works at runtime

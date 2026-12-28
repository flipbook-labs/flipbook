---
name: dev-env
description: "Set up, repair, and validate the Flipbook, Storyteller, and ModuleLoader development environment. Covers dependency installs, .env, the local `lute run check`, unit tests in CI and locally, testing local Storyteller or ModuleLoader changes inside Flipbook with the try-in scripts, verifying through StudioPlugins, and what counts as evidence that a fix works. Use when: first-time setup, tooling or packages look stale, running checks, tests cannot run, testing a Storyteller or ModuleLoader change in Flipbook, or deciding whether you have proven a fix."
---

# Dev Environment

Flipbook's `AGENTS.md` lists the tools and the common commands. This skill covers what it leaves out.

## Setup and repair

Run `rokit install` and then `lute run install` from the repo root. In Flipbook, the install also creates `.env` from `.env.template` when it's missing. The template's values are enough to build, lint, and analyze. The build fails without `BASE_URL`, so if a build says environment variables are missing, compare `.env` with the template.

`Packages/`, `RobloxPackages/`, `.lpm/`, `.env`, and `build/` are all gitignored. A new worktree starts with none of them, so run the install again in each one. Never edit them by hand.

`lute run install` also patches some third-party packages after fetching them, so a hand-edited `Packages/` does not survive it.

If `lute run` reports unresolved imports, rerun `lute run install`. It vendors the Lute packages from `pkg.luau` into `.lpm/<key>@<rev>`, so a missing or stale folder shows up as a failed `require` of an `@lpm/` module. That happens in a fresh worktree, or after a `rev` changes in `pkg.luau`. If rokit fails with "No such file or directory (os error 2)", it is invoking a tool it has not installed. Run `rokit install`.

## Checks

In Flipbook, `lute run check` is the local check for every change. It runs `changewrite check`, `lute setup`, lint, analyze, the `.lute` script specs, and a dev plugin build to a temporary file. In Storyteller and ModuleLoader, run `lute run lint` and `lute run analyze`. If analyze reports missing sourcemap or alias errors, rerun the install first.

### Unit tests

The Jest unit tests run in Roblox's cloud. CI runs them on every pull request, so push to a draft PR to get results. Same-repository PRs start them right away, and fork PRs wait for a maintainer to approve the run. Read the `tests` job's log with `gh pr checks` and `gh run view --log-failed`.

Running `lute run test` executes the suite from your machine when `ROBLOX_API_KEY` is set in `.env`, which saves a CI round trip while iterating. It builds a dev plugin, packs a test place, and runs Jest through Rocale. Running `lute run test --emulated` executes the same unit suite offline in the emulated runtime with no API key. Useful flags:

- `--filter <pattern>` runs only specs whose path matches.
- `--build-only` and `--run-only` split the build from the cloud run, with `--place` naming the file in between.
- `--emulated` runs the `*.spec.luau` unit suite in the emulated runtime.
- `--emulated --journeys` runs `*.journey.luau` modules in the emulated runtime (supports `--filter`).

### UI journeys

Tests that end in `.journey.luau` drive Flipbook with real layout and virtual mouse and keyboard input, so the headless Open Cloud run skips them. Most journeys run offline with `lute run test --emulated --journeys`, which renders into a `ScreenGui` in `PlayerGui`, needs no Studio install or Open Cloud key, and accepts `--filter`. Journeys that rely on Studio-only APIs not yet emulated, such as `liveEditing.journey` (`ScriptEditorService` open documents) and `InstancePicker.journey` (`StudioService:GetClassIcon`), run with `lute run test --studio` instead.

`lute run test --studio` needs Roblox Studio installed and signed in, needs no Open Cloud key, and also accepts `--filter`. The run builds the dev plugin into Studio's Plugins folder, opens an empty place in a new Studio with `--task RunScript`, and calls the dev plugin's `FlipbookTestGateway` to run Jest. Studio quits when the journeys finish, or is killed after five minutes. In Studio, journeys render into a `FlipbookTests` plugin widget and use the shared input helpers from `workspace/flipbook-journeys/src/input`, which wait for targets to be laid out first.

Only macOS has been tried. The Windows path finds Studio under `%LOCALAPPDATA%\Roblox\Versions` but hasn't been run.

## Testing Storyteller or ModuleLoader changes in Flipbook

Wally resolves only from its registry, so Flipbook cannot depend on a local checkout. Each dependency repo has a script that builds it and copies the build over the installed package in another checkout's `Packages/_Index`. Both scripts use `overlayWallyPackage` from flipbook-batteries. Pass the checkout's path, so a worktree under `.claude/worktrees/` gets the build rather than the main checkout.

- Storyteller: in the Storyteller repo, run `lute run try-in-flipbook --flipbook <path>`. Without `--flipbook`, it looks for a `flipbook` folder beside the Storyteller checkout or one of its parent folders.
- ModuleLoader: in the ModuleLoader repo, run `lute run try-in --storyteller <path> --flipbook <path>`. Pass either option alone to overlay one checkout. With both, it overlays ModuleLoader into each, then runs `try-in-flipbook` in that Storyteller checkout, so Flipbook also gets a Storyteller build from it.

Flipbook installs ModuleLoader only through Storyteller, under `Packages/_Index/flipbook-labs_module-loader@<version>`. The overlay finds every installed copy of the package, including ones another package brought in. It fails when the checkout doesn't install the package at all.

The overlay also rewrites the Wally link files that point at each copy, such as Storyteller's `ModuleLoader.lua`. wally-package-types generated those links' type re-exports from the released version, and a breaking build can remove a type a link still re-exports. The script prints each type a link gained or lost. When the build depends on a package the installed version didn't, it adds that link if the checkout installs the package, or prints a warning if it doesn't.

Then rebuild Flipbook with `lute run build plugin --channel dev --clean`, or run `lute run test`, which rebuilds on its own.

Three things trip this up:

- Flipbook's `lute run install` runs `wally install` again and discards the overlay. Overlay after installing, never before. The install can also leave a change in `wally.lock`. Revert it rather than commit it with the change you're testing.
- The overlay keeps the installed version's folder name. A ModuleLoader 1.0 build overlaid on a 0.13.0 install still sits in `flipbook-labs_module-loader@0.13.0`.
- ModuleLoader's overlay builds with the default prod channel, so it has no tests. Storyteller's builds with the dev channel and keeps its tests and stories.

## StudioPlugins

Do this only when the engineer asks. It tests FlipbookCore inside the StudioPlugins Flipbook plugin. Build the bundle with `lute run build --target rotriever --clean`. The output lands in `build/flipbook-core-rotriever`. The engineer points StudioPlugins at that path and runs its watcher. Rebuild the bundle after each change and let the watcher reload the plugin. Ask the engineer for the StudioPlugins build command rather than guessing it.

## What counts as evidence

A fix is proven by a spec that fails without the change and passes with it. If the area has no spec, a recorded manual recipe in Studio with concrete observations is the fallback. Passing tests alone do not prove the fix, since they show only that nothing existing broke. Reading the code and judging it correct is not evidence either.

Cloud tests cannot see a failure in `ContextProviders`. React's error boundary catches the error, the test sees an empty tree, and the test passes. A `FIXME` in `createFlipbookApp` marks this gap. If you change context providers or app startup, open the built plugin in Studio and confirm the UI renders with no errors in Output.

Tests also cannot see visual changes. Jest renders to Instances, not pixels, so check layout, color, and font changes in Studio.

## Re-verify

**Re-verify these claims when this skill next loads.** Run these from the repo root. A command that fails or prints nothing means the skill needs updating:

```sh
ls .lute/install.luau .lute/build.luau .lute/test.luau .lute/lint.luau .lute/analyze.luau .lute/check.luau
grep -n -E "build-only|run-only|\"studio\"" .lute/test.luau
grep -n "studio" workspace/test-runner/src/jest.config.luau
grep -n ROBLOX_API_KEY .env.template
git grep -n FIXME -- workspace/flipbook-core/src/createFlipbookApp.luau
```

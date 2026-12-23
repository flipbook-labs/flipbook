# FlipbookJourneys

FlipbookJourneys provides the Story Journeys runner, interactive playback controller, `QueryDescendants` selectors, virtual mouse cursor, and end-to-end `.journey.luau` Studio specs.

Ships with the plugin as a workspace dependency (`*.journey.luau` and `*.spec.luau` files are pruned from production builds).

## Surface

- **Runner**: `journey`, `normalizeJourney`, `createJourneyContext`, `createRunController`, `createJourneyPlayer`, `runJourney`, `runStoryJourney`, `PlaybackMode`, `StepStatus`
- **Selectors**: `collectSearchRoots`, `queryShown`, `queryShownByText`, `queryShownByPlaceholder`, `isShown`, `describeMatches`, `describeScreen`
- **Input**: `clickAsync`, `dragAsync`, `typeAsync`, `pressKeyAsync`, `scrollIntoView`, `inputTiming`, `virtualCursor`

## Run Studio journeys

```sh
lute run test --studio
```

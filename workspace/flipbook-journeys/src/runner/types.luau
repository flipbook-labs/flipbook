local FlipbookApi = require("@workspace/flipbook-api/src")

local PlaybackMode = require("@root/runner/PlaybackMode")
local StepStatus = require("@root/runner/StepStatus")

export type Journey = FlipbookApi.Journey
export type JourneyAction = FlipbookApi.JourneyAction
export type JourneyConfig = FlipbookApi.JourneyConfig
export type JourneyContext = FlipbookApi.JourneyContext
export type JourneyPlayFn = FlipbookApi.JourneyPlayFn
export type StoryJourneys = FlipbookApi.StoryJourneys

export type StepStatus = StepStatus.StepStatus
export type PlaybackMode = PlaybackMode.PlaybackMode

export type NormalizedJourney = {
	startTime: number,
	actions: { [string]: JourneyAction },
	play: JourneyPlayFn,
}

export type StepRecord = {
	index: number,
	kind: string,
	label: string,
	status: StepStatus,
	duration: number,
	problem: string?,
}

export type RunControllerOptions = {
	speed: number?,
	fastForward: boolean?,
	fastForwardUntilStep: number?,
	pauseAfterStep: number?,
	onPauseChange: ((isPaused: boolean) -> ())?,
}

export type JourneyRunController = {
	pause: () -> (),
	resume: () -> (),
	cancel: () -> (),
	setSpeed: (speed: number) -> (),
	getSpeed: () -> number,
	isPaused: () -> boolean,
	isCancelled: () -> boolean,
	isFastForwarding: (stepIndex: number) -> boolean,
	shouldPauseAfter: (stepIndex: number) -> boolean,
	clearPauseTarget: () -> (),
}

export type JourneyContextOptions = {
	widget: DockWidgetPluginGui,
	getRoots: () -> { Instance },
	actions: { [string]: JourneyAction }?,
	controller: JourneyRunController?,
	fastForward: boolean?,
	settleAfterInput: boolean?,
	waitTimeout: number?,
	settleSeconds: number?,
	settleTimeout: number?,
	setControl: ((name: string, value: unknown) -> ())?,
	wrapFrame: ((callback: () -> ()) -> ())?,
	onStepsChanged: ((steps: { StepRecord }) -> ())?,
}

export type JourneyRunOptions = {
	widget: DockWidgetPluginGui,
	getRoots: () -> { Instance },
	controller: JourneyRunController?,
	fastForward: boolean?,
	settleAfterInput: boolean?,
	waitTimeout: number?,
	settleSeconds: number?,
	settleTimeout: number?,
	setControl: ((name: string, value: unknown) -> ())?,
	wrapFrame: ((callback: () -> ()) -> ())?,
	onStepsChanged: ((steps: { StepRecord }) -> ())?,
}

export type JourneyRunResult = {
	status: PlaybackMode,
	steps: { StepRecord },
	problem: string?,
	duration: number,
}

export type RunStoryJourneyOptions = {
	widget: DockWidgetPluginGui,
	controller: JourneyRunController?,
	fastForward: boolean?,
	settleAfterInput: boolean?,
	waitTimeout: number?,
	settleSeconds: number?,
	settleTimeout: number?,
	extraProps: { [string]: unknown }?,
	onStepsChanged: ((steps: { StepRecord }) -> ())?,
}

return {}

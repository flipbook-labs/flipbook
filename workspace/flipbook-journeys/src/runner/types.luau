local Storyteller = require("@pkg/Storyteller")

local PlaybackMode = require("@root/runner/PlaybackMode")
local StepStatus = require("@root/runner/StepStatus")

export type StoryControlValue = Storyteller.StoryControlValue

-- Journey actions accept arbitrary caller-defined arguments and return values.
-- lute-lint-ignore(no_any)
export type JourneyAction = (...any) -> ...any

-- lute-lint-ignore(no_any)
export type JourneyContext = {
	query: (selector: string) -> { GuiObject },
	waitFor: (selector: string) -> GuiObject,
	waitForGone: (selector: string) -> (),
	click: (target: string | GuiObject) -> (),
	drag: (target: string | GuiObject, delta: Vector2, duration: number?) -> (),
	type: (target: string | GuiObject, text: string) -> (),
	press: (keyCode: Enum.KeyCode) -> (),
	clickText: (text: string, className: string?) -> (),
	typeInto: (placeholder: string, text: string) -> (),
	waitForText: (text: string, className: string?) -> GuiObject,
	waitForTextGone: (text: string, className: string?) -> (),
	hasText: (text: string, className: string?) -> boolean,
	expectVisible: (target: string | GuiObject) -> (),
	expectHidden: (selector: string) -> (),
	expectText: (text: string, className: string?) -> (),
	expectTextGone: (text: string, className: string?) -> (),
	wait: (seconds: number) -> (),
	settle: () -> (),
	setControl: (name: string, value: StoryControlValue | { StoryControlValue }) -> (),
	action: (name: string, ...any) -> ...any,
	step: (label: string, callback: () -> ()) -> (),
}

export type JourneyPlayFn = (j: JourneyContext) -> ()

-- lute-lint-ignore(no_any)
export type JourneyConfig = {
	startTime: number?,
	actions: any,
	play: JourneyPlayFn,
}

export type Journey = JourneyConfig | JourneyPlayFn

export type StoryJourneys = {
	[string]: Journey,
}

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
	shouldCancel: (() -> boolean)?,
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

export type JourneyPlayerState = {
	mode: PlaybackMode,
	speed: number,
	steps: { StepRecord },
	problem: string?,
	duration: number?,
}

export type JourneyPlayerOptions = {
	speed: number?,
	onStateChange: ((state: JourneyPlayerState) -> ())?,
}

export type JourneyPlayerPlayOptions = {
	widget: DockWidgetPluginGui,
	getRoots: () -> { Instance },
	setControl: ((name: string, value: unknown) -> ())?,
	shouldCancel: (() -> boolean)?,
	resetStory: (() -> ())?,
	pauseAfterStep: number?,
}

export type JourneyPlayer = {
	getState: () -> JourneyPlayerState,
	play: (journey: Journey, options: JourneyPlayerPlayOptions) -> (),
	pauseOrResume: () -> (),
	stop: (resetStory: (() -> ())?) -> (),
	cancel: () -> (),
	reset: () -> (),
	setSpeed: (speed: number) -> (),
	destroy: () -> (),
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

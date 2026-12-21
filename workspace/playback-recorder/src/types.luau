local PlaybackMode = require("@root/Enums/PlaybackMode")
local StepKind = require("@root/Enums/StepKind")
local StepStatus = require("@root/Enums/StepStatus")

export type PlaybackMode = PlaybackMode.PlaybackMode
export type StepKind = StepKind.StepKind
export type StepStatus = StepStatus.StepStatus

export type Position2D = {
	x: number,
	y: number,
}

export type ViewportSize = {
	width: number,
	height: number,
}

export type TargetSelector = {
	text: string?,
	className: string?,
	placeholder: string?,
	image: string?,
	testId: string?,
	fallbackPos: Position2D?,
	isAmbiguous: boolean?,
}

export type ActionArgs = { [string]: string }

export type JourneyStep = {
	id: string,
	time: number,
	kind: StepKind,
	label: string,
	target: TargetSelector?,
	value: string?,
	actionName: string?,
	actionArgs: ActionArgs?,
}

export type Journey = {
	id: string,
	name: string,
	targetId: string,
	viewport: ViewportSize?,
	steps: { JourneyStep },
}

export type CustomActionDefinition = {
	name: string,
	label: string,
	description: string,
	defaultArgs: ActionArgs,
	run: (args: ActionArgs) -> (),
}

export type MountedTarget = {
	destroy: () -> (),
	actions: { CustomActionDefinition }?,
}

export type PlaybackTarget = {
	id: string,
	name: string,
	mount: (container: Frame, overlayGui: GuiBase2d) -> MountedTarget,
}

export type StepExecutionResult = {
	isSuccess: boolean,
	problem: string?,
	clickPoint: Vector2?,
}

return {}

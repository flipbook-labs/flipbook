local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local PlaybackMode = require("@root/Enums/PlaybackMode")
local StageViewport = require("@root/UI/StageViewport")
local StepInspector = require("@root/UI/StepInspector")
local StepKind = require("@root/Enums/StepKind")
local StepStatus = require("@root/Enums/StepStatus")
local TimelineCanvas = require("@root/UI/TimelineCanvas")
local attachStageRecorder = require("@root/Engine/attachStageRecorder")
local executeStepAsync = require("@root/Engine/executeStepAsync")
local openJourneyScript = require("@root/Engine/openJourneyScript")
local types = require("@root/types")

local e = React.createElement

type CustomActionDefinition = types.CustomActionDefinition
type Journey = types.Journey
type JourneyStep = types.JourneyStep
type MountedTarget = types.MountedTarget
type PlaybackMode = types.PlaybackMode
type PlaybackTarget = types.PlaybackTarget
type StepStatus = types.StepStatus
type StopRecordingFn = () -> ()
type ViewportSize = types.ViewportSize

export type AutomationHandle = {
	selectJourney: (journeyId: string) -> (),
	playFrom: (startTime: number) -> (boolean, string?),
	stopAndReset: () -> (),
	getState: () -> { [string]: unknown },
}

export type Props = {
	plugin: Plugin,
	widget: DockWidgetPluginGui,
	targets: { PlaybackTarget },
	journeys: { Journey },
	onReady: ((handle: AutomationHandle) -> ())?,
}

local SPEED_SEGMENTS = {
	{ id = "0.5", text = "0.5x" },
	{ id = "1", text = "1x" },
	{ id = "2", text = "2x" },
	{ id = "4", text = "4x" },
}

local VIEWPORT_PRESETS: { { id: string, text: string, size: ViewportSize? } } = {
	{ id = "fill", text = "Fill Stage", size = nil },
	{ id = "800x600", text = "800 x 600", size = { width = 800, height = 600 } },
	{ id = "960x540", text = "960 x 540", size = { width = 960, height = 540 } },
	{ id = "420x520", text = "420 x 520 (Compact)", size = { width = 420, height = 520 } },
}

local function cloneJourney(journey: Journey): Journey
	local clonedSteps: { JourneyStep } = {}
	for _, step in journey.steps do
		local cloned = table.clone(step)
		if step.target then
			cloned.target = table.clone(step.target)
		end
		if step.actionArgs then
			cloned.actionArgs = table.clone(step.actionArgs)
		end
		table.insert(clonedSteps, cloned)
	end
	return {
		id = journey.id,
		name = journey.name,
		targetId = journey.targetId,
		viewport = if journey.viewport then table.clone(journey.viewport) else nil,
		steps = clonedSteps,
	}
end

local function PlaybackApp(props: Props)
	local selectedTargetId, setSelectedTargetId = React.useState(function()
		return props.targets[1].id
	end)
	local journey, setJourney = React.useState(function()
		return cloneJourney(props.journeys[1])
	end)
	local selectedStepId, setSelectedStepId = React.useState(function(): string?
		local first = props.journeys[1].steps[1]
		return if first then first.id else nil
	end)
	local viewportPresetId, setViewportPresetId = React.useState("fill")
	local mode: PlaybackMode, setMode = React.useState<<PlaybackMode>>(PlaybackMode.Edit)
	local stepStatuses, setStepStatuses = React.useState<<{ [string]: StepStatus }>>({})
	local stepProblems, setStepProblems = React.useState<<{ [string]: string }>>({})
	local playheadTime, setPlayheadTime = React.useState(0)
	local speedId, setSpeedId = React.useState("1")
	local pixelsPerSecond, setPixelsPerSecond = React.useState(140)
	local cursorPos, setCursorPos = React.useState<<Vector2?>>(nil)
	local statusText, setStatusText = React.useState("Ready — edit markers on the timeline or press Play / Record")
	local availableActions, setAvailableActions = React.useState<<{ CustomActionDefinition }>>({})

	local stageRef = React.useRef<<Frame?>>(nil)
	local mountedTargetRef = React.useRef<<MountedTarget?>>(nil)
	local actionsByNameRef = React.useRef<<{ [string]: CustomActionDefinition }>>({})
	local modeRef = React.useRef<<PlaybackMode>>(PlaybackMode.Edit)
	local playbackRunIdRef = React.useRef(0)
	local stopRecordingRef = React.useRef<<StopRecordingFn?>>(nil)

	modeRef.current = mode

	local selectedTarget = props.targets[1]
	for _, target in props.targets do
		if target.id == selectedTargetId then
			selectedTarget = target
			break
		end
	end

	local selectedViewport: ViewportSize? = nil
	for _, preset in VIEWPORT_PRESETS do
		if preset.id == viewportPresetId then
			selectedViewport = preset.size
			break
		end
	end

	local unmountTarget = React.useCallback(function()
		local current = mountedTargetRef.current
		if current then
			mountedTargetRef.current = nil
			pcall(current.destroy)
		end
		actionsByNameRef.current = {}
		setAvailableActions({})
	end, {})

	local mountTarget = React.useCallback(function(target: PlaybackTarget)
		unmountTarget()
		local stage = stageRef.current
		if not stage then
			return
		end

		local mounted = target.mount(stage, props.widget)
		mountedTargetRef.current = mounted

		local actions: { CustomActionDefinition } = mounted.actions or {}
		local lookup: { [string]: CustomActionDefinition } = {}
		for _, action in actions do
			lookup[action.name] = action
		end
		actionsByNameRef.current = lookup
		setAvailableActions(actions)
	end, { props.widget, unmountTarget } :: { unknown })

	React.useEffect(function()
		local isCancelled = false
		-- Defer mounting so a React target inside the stage does not trigger
		-- flushSync inside PlaybackApp's own lifecycle commit.
		task.defer(function()
			if not isCancelled then
				mountTarget(selectedTarget)
			end
		end)
		return function()
			isCancelled = true
			task.defer(unmountTarget)
		end
	end, { selectedTarget, mountTarget, unmountTarget } :: { unknown })

	local stopRecording = React.useCallback(function()
		if stopRecordingRef.current then
			stopRecordingRef.current()
			stopRecordingRef.current = nil
		end
		if modeRef.current == PlaybackMode.Recording then
			setMode(PlaybackMode.Edit)
		end
	end, {})

	local stopAndReset = React.useCallback(function()
		playbackRunIdRef.current += 1
		stopRecording()
		setMode(PlaybackMode.Edit)
		setPlayheadTime(0)
		setStepStatuses({})
		setStepProblems({})
		setCursorPos(nil)
		mountTarget(selectedTarget)
		setStatusText(`Reset "{selectedTarget.name}" to 0.00s`)
	end, { selectedTarget, mountTarget, stopRecording } :: { unknown })

	local function waitIfPaused(runId: number): boolean
		while modeRef.current == PlaybackMode.Paused do
			if playbackRunIdRef.current ~= runId then
				return false
			end
			RunService.Heartbeat:Wait()
		end
		return playbackRunIdRef.current == runId
	end

	local playFromAsync = React.useCallback(
		function(startAtTime: number, shouldResetFirst: boolean): (boolean, string?)
			local stage = stageRef.current
			if not stage then
				return false, "Stage is not mounted"
			end

			stopRecording()
			playbackRunIdRef.current += 1
			local runId = playbackRunIdRef.current

			if shouldResetFirst then
				mountTarget(selectedTarget)
				-- Give React and Storyteller a moment to finish mounting and layout.
				task.wait(0.6)
			end

			local sorted = table.clone(journey.steps)
			table.sort(sorted, function(a, b)
				if a.time == b.time then
					return a.id < b.id
				end
				return a.time < b.time
			end)

			local speed = tonumber(speedId) or 1
			setMode(PlaybackMode.Playing)
			modeRef.current = PlaybackMode.Playing
			setStepStatuses({})
			setStepProblems({})
			setCursorPos(nil)

			local isSeeking = startAtTime > 0.01
			setStatusText(
				if isSeeking
					then `Fast-forwarding to {string.format("%.1fs", startAtTime)}, then playing at {speed}x...`
					else `Playing "{journey.name}" at {speed}x...`
			)

			local currentTime = 0
			setPlayheadTime(0)

			local allPassed = true
			local firstProblem: string? = nil

			for _, step in sorted do
				if not waitIfPaused(runId) then
					return false, "Stopped"
				end

				local isFastForward = isSeeking and step.time < startAtTime - 0.001

				if not isFastForward then
					local gap = math.max(0, step.time - currentTime)
					if gap > 0 then
						local scaledGap = gap / speed
						local gapStart = os.clock()
						local elapsedGap = 0
						while elapsedGap < scaledGap do
							if not waitIfPaused(runId) then
								return false, "Stopped"
							end
							local now = os.clock()
							local delta = now - gapStart
							gapStart = now
							elapsedGap += delta
							local alpha = math.clamp(elapsedGap / scaledGap, 0, 1)
							setPlayheadTime(currentTime + gap * alpha)
							RunService.Heartbeat:Wait()
						end
					end
				end

				if not waitIfPaused(runId) then
					return false, "Stopped"
				end

				currentTime = step.time
				setPlayheadTime(step.time)
				setSelectedStepId(step.id)
				setStepStatuses(function(prev)
					local nextMap = table.clone(prev)
					nextMap[step.id] = StepStatus.Running
					return nextMap
				end)

				local result = executeStepAsync({
					widget = props.widget,
					stage = stage,
					actionsByName = actionsByNameRef.current,
					step = step,
					speedMultiplier = speed,
					isFastForward = isFastForward,
					onCursorMove = function(stageRelativePos)
						setCursorPos(stageRelativePos)
					end,
				})

				if playbackRunIdRef.current ~= runId then
					return false, "Stopped"
				end

				setStepStatuses(function(prev)
					local nextMap = table.clone(prev)
					local nextStatus: StepStatus = if result.isSuccess then StepStatus.Passed else StepStatus.Failed
					nextMap[step.id] = nextStatus
					return nextMap
				end)

				if not result.isSuccess then
					allPassed = false
					firstProblem = result.problem or "Step failed"
					setStepProblems(function(prev)
						local nextMap = table.clone(prev)
						nextMap[step.id] = firstProblem :: string
						return nextMap
					end)
					setStatusText(`Failed at {step.label}: {firstProblem}`)
					break
				end
			end

			if playbackRunIdRef.current == runId then
				setMode(PlaybackMode.Edit)
				modeRef.current = PlaybackMode.Edit
				setCursorPos(nil)
				if allPassed then
					setStatusText(`Passed all {#sorted} steps on {selectedTarget.name}`)
				end
			end

			return allPassed, firstProblem
		end,
		{
			props.widget,
			selectedTarget,
			mountTarget,
			journey,
			speedId,
			stopRecording,
		} :: { unknown }
	)

	local selectJourneyById = React.useCallback(function(journeyId: string)
		for _, item in props.journeys do
			if item.id == journeyId then
				playbackRunIdRef.current += 1
				stopRecording()
				setMode(PlaybackMode.Edit)
				setSelectedTargetId(item.targetId)
				setJourney(cloneJourney(item))
				setSelectedStepId(if #item.steps > 0 then item.steps[1].id else nil)
				setStepStatuses({})
				setStepProblems({})
				setPlayheadTime(0)
				setCursorPos(nil)
				setStatusText(`Loaded "{item.name}"`)
				return
			end
		end
	end, { props.journeys, stopRecording } :: { unknown })

	React.useEffect(
		function()
			if props.onReady then
				props.onReady({
					selectJourney = selectJourneyById,
					playFrom = function(startTime: number)
						return playFromAsync(startTime, true)
					end,
					stopAndReset = stopAndReset,
					getState = function()
						return {
							targetId = selectedTargetId,
							journeyId = journey.id,
							stepCount = #journey.steps,
							mode = mode,
							statusText = statusText,
						}
					end,
				})
			end
		end,
		{
			props.onReady,
			selectJourneyById,
			playFromAsync,
			stopAndReset,
			selectedTargetId,
			journey,
			mode,
			statusText,
		} :: { unknown }
	)

	local toggleRecording = React.useCallback(
		function()
			if mode == PlaybackMode.Recording then
				stopRecording()
				setStatusText("Recording stopped — adjust markers or press Replay")
				return
			end

			local stage = stageRef.current
			if not stage then
				return
			end

			playbackRunIdRef.current += 1
			mountTarget(selectedTarget)
			setJourney({
				id = `recorded-{HttpService:GenerateGUID(false):sub(1, 4)}`,
				name = `Recorded on {selectedTarget.name}`,
				targetId = selectedTarget.id,
				viewport = selectedViewport,
				steps = {},
			})
			setStepStatuses({})
			setStepProblems({})
			setPlayheadTime(0)
			setCursorPos(nil)
			setMode(PlaybackMode.Recording)
			setStatusText(`Recording interactions on "{selectedTarget.name}"...`)

			stopRecordingRef.current = attachStageRecorder(stage, function(newStep)
				setJourney(function(prev)
					local nextSteps = table.clone(prev.steps)
					table.insert(nextSteps, newStep)
					return {
						id = prev.id,
						name = prev.name,
						targetId = prev.targetId,
						viewport = prev.viewport,
						steps = nextSteps,
					}
				end)
				setSelectedStepId(newStep.id)
				setPlayheadTime(newStep.time)
				setStatusText(`Captured {newStep.label} at {string.format("%.1fs", newStep.time)}`)
			end)
		end,
		{
			mode,
			selectedTarget,
			selectedViewport,
			mountTarget,
			stopRecording,
		} :: { unknown }
	)

	React.useEffect(function()
		return function()
			playbackRunIdRef.current += 1
			stopRecording()
		end
	end, { stopRecording })

	local isLocked = mode == PlaybackMode.Playing or mode == PlaybackMode.Paused

	local duration = 5
	for _, step in journey.steps do
		if step.time + 0.5 > duration then
			duration = step.time + 0.5
		end
	end

	local selectedStep: JourneyStep? = nil
	for _, step in journey.steps do
		if step.id == selectedStepId then
			selectedStep = step
			break
		end
	end

	local targetItems = {}
	for _, target in props.targets do
		table.insert(targetItems, {
			id = target.id,
			text = target.name,
		})
	end

	local journeyItems = {}
	for _, item in props.journeys do
		table.insert(journeyItems, {
			id = item.id,
			text = item.name,
		})
	end

	local viewportItems = {}
	for _, preset in VIEWPORT_PRESETS do
		table.insert(viewportItems, {
			id = preset.id,
			text = preset.text,
		})
	end

	return e(Foundation.View, {
		tag = "size-full bg-surface-100 col",
	}, {
		HeaderBar = e(Foundation.View, {
			tag = "size-full-0 auto-y bg-surface-200 padding-small row align-y-center gap-small",
			LayoutOrder = 1,
		}, {
			TargetDropdown = e(Foundation.Dropdown.Root, {
				size = Foundation.Enums.InputSize.XSmall,
				label = "",
				width = UDim.new(0, 170),
				value = selectedTargetId,
				items = targetItems,
				isDisabled = isLocked,
				onItemChanged = function(id)
					setSelectedTargetId(`{id}`)
				end,
				LayoutOrder = 1,
			}),

			JourneyDropdown = e(Foundation.Dropdown.Root, {
				size = Foundation.Enums.InputSize.XSmall,
				label = "",
				width = UDim.new(0, 260),
				value = journey.id,
				items = journeyItems,
				isDisabled = isLocked,
				onItemChanged = function(id)
					selectJourneyById(`{id}`)
				end,
				LayoutOrder = 2,
			}),

			ViewportDropdown = e(Foundation.Dropdown.Root, {
				size = Foundation.Enums.InputSize.XSmall,
				label = "",
				width = UDim.new(0, 155),
				value = viewportPresetId,
				items = viewportItems,
				isDisabled = isLocked,
				onItemChanged = function(id)
					setViewportPresetId(`{id}`)
				end,
				LayoutOrder = 3,
			}),

			Spacer = e("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 1),
				LayoutOrder = 4,
			}, {
				Flex = e("UIFlexItem", {
					FlexMode = Enum.UIFlexMode.Grow,
				}),
			}),

			ExportButton = e(Foundation.Button, {
				text = "Export .journey.luau",
				icon = Foundation.Enums.IconName.Code,
				size = Foundation.Enums.ButtonSize.XSmall,
				variant = Foundation.Enums.ButtonVariant.Standard,
				onActivated = function()
					local exported = openJourneyScript(props.plugin, journey)
					setStatusText(`Opened {exported:GetFullName()} in Script Editor`)
				end,
				LayoutOrder = 5,
			}),
		}),

		Divider1 = e(Foundation.Divider, { LayoutOrder = 2 }),

		StageArea = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 320),
			LayoutOrder = 3,
		}, {
			Flex = e("UIFlexItem", {
				FlexMode = Enum.UIFlexMode.Grow,
			}),
			Stage = e(StageViewport, {
				stageRef = stageRef,
				viewport = selectedViewport,
				mode = mode,
				cursorPos = cursorPos,
				targetName = selectedTarget.name,
			}),
		}),

		Divider2 = e(Foundation.Divider, { LayoutOrder = 4 }),

		TransportBar = e(Foundation.View, {
			tag = "size-full-0 auto-y bg-surface-200 padding-small row align-y-center gap-small",
			LayoutOrder = 5,
		}, {
			RecordButton = e(Foundation.Button, {
				text = if mode == PlaybackMode.Recording then "Stop Rec" else "Record",
				icon = Foundation.Enums.IconName.Circle,
				size = Foundation.Enums.ButtonSize.XSmall,
				variant = if mode == PlaybackMode.Recording
					then Foundation.Enums.ButtonVariant.Alert
					else Foundation.Enums.ButtonVariant.Standard,
				isDisabled = isLocked,
				onActivated = toggleRecording,
				LayoutOrder = 1,
			}),

			PlayPauseButton = e(Foundation.Button, {
				text = if mode == PlaybackMode.Playing
					then "Pause"
					elseif mode == PlaybackMode.Paused then "Resume"
					else "Play",
				icon = if mode == PlaybackMode.Playing
					then Foundation.Enums.IconName.PauseSmall
					else Foundation.Enums.IconName.PlaySmall,
				size = Foundation.Enums.ButtonSize.XSmall,
				variant = Foundation.Enums.ButtonVariant.Emphasis,
				isDisabled = mode == PlaybackMode.Recording,
				onActivated = function()
					if mode == PlaybackMode.Playing then
						setMode(PlaybackMode.Paused)
						setStatusText(`Paused at {string.format("%.2fs", playheadTime)}`)
					elseif mode == PlaybackMode.Paused then
						setMode(PlaybackMode.Playing)
						setStatusText(`Resumed at {string.format("%.2fs", playheadTime)}`)
					else
						task.spawn(function()
							playFromAsync(playheadTime, true)
						end)
					end
				end,
				LayoutOrder = 2,
			}),

			StopButton = e(Foundation.Button, {
				text = "Stop",
				icon = Foundation.Enums.IconName.SquareSmall,
				size = Foundation.Enums.ButtonSize.XSmall,
				variant = Foundation.Enums.ButtonVariant.Standard,
				onActivated = stopAndReset,
				LayoutOrder = 3,
			}),

			ReplayButton = e(Foundation.Button, {
				text = "Replay",
				icon = Foundation.Enums.IconName.ArrowSpinCounterClockwise,
				size = Foundation.Enums.ButtonSize.XSmall,
				variant = Foundation.Enums.ButtonVariant.Standard,
				isDisabled = mode == PlaybackMode.Recording,
				onActivated = function()
					task.spawn(function()
						playFromAsync(0, true)
					end)
				end,
				LayoutOrder = 4,
			}),

			TimeReadout = e("TextLabel", {
				BackgroundColor3 = Color3.fromRGB(22, 24, 30),
				BorderSizePixel = 0,
				Font = Enum.Font.RobotoMono,
				Text = string.format("%05.2fs / %05.2fs", playheadTime, duration),
				TextColor3 = Color3.fromRGB(232, 236, 245),
				TextSize = 12,
				Size = UDim2.fromOffset(124, 26),
				LayoutOrder = 5,
			}, {
				Corner = e("UICorner", {
					CornerRadius = UDim.new(0, 6),
				}),
				Stroke = e("UIStroke", {
					Color = Color3.fromRGB(62, 67, 80),
					Thickness = 1,
				}),
			}),

			SpeedControl = e(Foundation.SegmentedControl, {
				size = Foundation.Enums.InputSize.XSmall,
				segments = SPEED_SEGMENTS,
				value = speedId,
				onActivated = function(id)
					setSpeedId(`{id}`)
				end,
				LayoutOrder = 6,
			}),

			Status = e(Foundation.Text, {
				tag = "auto-xy text-caption-medium content-muted",
				Text = statusText,
				LayoutOrder = 7,
			}),
		}),

		Divider3 = e(Foundation.Divider, { LayoutOrder = 6 }),

		TimelineArea = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 218),
			LayoutOrder = 7,
		}, {
			Timeline = e(TimelineCanvas, {
				steps = journey.steps,
				selectedStepId = selectedStepId,
				stepStatuses = stepStatuses,
				playheadTime = playheadTime,
				duration = duration,
				pixelsPerSecond = pixelsPerSecond,
				isLocked = isLocked,
				hasCustomActions = #availableActions > 0,
				onSelectStep = setSelectedStepId,
				onMoveStep = function(stepId: string, newTime: number)
					setJourney(function(prev)
						local nextSteps = table.clone(prev.steps)
						for index, step in nextSteps do
							if step.id == stepId then
								local updated = table.clone(step)
								updated.time = newTime
								nextSteps[index] = updated
								break
							end
						end
						return {
							id = prev.id,
							name = prev.name,
							targetId = prev.targetId,
							viewport = prev.viewport,
							steps = nextSteps,
						}
					end)
				end,
				onScrub = function(newTime: number)
					if not isLocked then
						setPlayheadTime(newTime)
					end
				end,
				onZoomChange = setPixelsPerSecond,
				onAddAssert = function()
					local nextTime = math.floor((playheadTime + 0.3) * 10 + 0.5) / 10
					local newStep: JourneyStep = {
						id = `assert-{HttpService:GenerateGUID(false):sub(1, 5)}`,
						time = nextTime,
						kind = StepKind.AssertVisible,
						label = 'Expect "Text"',
						target = {
							text = "Text",
						},
					}
					setJourney(function(prev)
						local nextSteps = table.clone(prev.steps)
						table.insert(nextSteps, newStep)
						return {
							id = prev.id,
							name = prev.name,
							targetId = prev.targetId,
							viewport = prev.viewport,
							steps = nextSteps,
						}
					end)
					setSelectedStepId(newStep.id)
				end,
				onAddAction = function()
					local firstAction = availableActions[1]
					if not firstAction then
						return
					end
					local nextTime = math.floor((playheadTime + 0.3) * 10 + 0.5) / 10
					local newStep: JourneyStep = {
						id = `act-{HttpService:GenerateGUID(false):sub(1, 5)}`,
						time = nextTime,
						kind = StepKind.Action,
						label = firstAction.label,
						actionName = firstAction.name,
						actionArgs = table.clone(firstAction.defaultArgs),
					}
					setJourney(function(prev)
						local nextSteps = table.clone(prev.steps)
						table.insert(nextSteps, newStep)
						return {
							id = prev.id,
							name = prev.name,
							targetId = prev.targetId,
							viewport = prev.viewport,
							steps = nextSteps,
						}
					end)
					setSelectedStepId(newStep.id)
				end,
			}),
		}),

		Divider4 = e(Foundation.Divider, { LayoutOrder = 8 }),

		InspectorArea = e("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 120),
			LayoutOrder = 9,
		}, {
			Inspector = e(StepInspector, {
				step = selectedStep,
				status = if selectedStep then stepStatuses[selectedStep.id] else nil,
				problem = if selectedStep then stepProblems[selectedStep.id] else nil,
				isLocked = isLocked,
				availableActions = availableActions,
				onUpdateStep = function(updatedStep)
					setJourney(function(prev)
						local nextSteps = table.clone(prev.steps)
						for index, step in nextSteps do
							if step.id == updatedStep.id then
								nextSteps[index] = updatedStep
								break
							end
						end
						return {
							id = prev.id,
							name = prev.name,
							targetId = prev.targetId,
							viewport = prev.viewport,
							steps = nextSteps,
						}
					end)
				end,
				onDeleteStep = function(stepId)
					setJourney(function(prev)
						local nextSteps: { JourneyStep } = {}
						for _, step in prev.steps do
							if step.id ~= stepId then
								table.insert(nextSteps, step)
							end
						end
						return {
							id = prev.id,
							name = prev.name,
							targetId = prev.targetId,
							viewport = prev.viewport,
							steps = nextSteps,
						}
					end)
					setSelectedStepId(nil)
				end,
				onPlayFromStep = function(step)
					task.spawn(function()
						playFromAsync(step.time, true)
					end)
				end,
			}),
		}),
	})
end

return PlaybackApp

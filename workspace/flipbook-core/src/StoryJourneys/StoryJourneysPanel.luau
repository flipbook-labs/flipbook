local RunService = game:GetService("RunService")

local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local ReactCharm = require("@pkg/ReactCharm")
local Storyteller = require("@pkg/Storyteller")

local AppMode = require("@root/Enums/AppMode")
local FlipbookStoreContext = require("@root/FlipbookStore/FlipbookStoreContext")

local Button = Foundation.Button
local Divider = Foundation.Divider
local ScrollView = Foundation.ScrollView
local Text = Foundation.Text
local View = Foundation.View

local e = React.createElement
local useCallback = React.useCallback
local useEffect = React.useEffect
local useMemo = React.useMemo
local useOverlay = Foundation.Hooks.useOverlay
local useRef = React.useRef
local useSignalState = ReactCharm.useSignalState
local useState = React.useState

local PlaybackMode = FlipbookJourneys.PlaybackMode
local StepStatus = FlipbookJourneys.StepStatus

type JourneyRunController = FlipbookJourneys.JourneyRunController
type PlaybackMode = FlipbookJourneys.PlaybackMode
type StepRecord = FlipbookJourneys.StepRecord
type StoryJourneys = FlipbookJourneys.StoryJourneys

local SPEED_OPTIONS = { 0.5, 1, 2 }

export type StoryJourneysPanelProps = {
	controlsSchema: Storyteller.StoryControlsSchema?,
	journeys: StoryJourneys,
	storyKey: unknown,
	onResetStory: () -> (),
}

local function findHostWidget(instance: Instance?): DockWidgetPluginGui?
	if instance == nil then
		return nil
	end
	if instance:IsA("DockWidgetPluginGui") then
		return instance
	end
	return instance:FindFirstAncestorWhichIsA("DockWidgetPluginGui")
end

--[[
	Returns the Story's mounted preview container plus any generic sibling
	overlay containers inside `overlayGui` or `widget` that are not ancestors
	of the Story preview (avoiding Flipbook's own sidebar, topbar, and panels).
]]
local function collectGenericSearchRoots(
	storyContainer: Instance?,
	overlayGui: Instance?,
	widget: DockWidgetPluginGui?
): { Instance }
	local roots: { Instance } = {}
	local seen: { [Instance]: boolean } = {}

	local function addRoot(candidate: Instance)
		if not seen[candidate] then
			seen[candidate] = true
			table.insert(roots, candidate)
		end
	end

	if storyContainer then
		addRoot(storyContainer)
	end

	local function addSiblingOverlays(host: Instance?)
		if not host or not storyContainer then
			return
		end
		for _, child in host:GetChildren() do
			if
				child ~= storyContainer
				and child.Name ~= FlipbookJourneys.virtualCursor.OVERLAY_NAME
				and not storyContainer:IsDescendantOf(child)
			then
				addRoot(child)
			end
		end
	end

	addSiblingOverlays(overlayGui)
	if widget and widget ~= overlayGui then
		addSiblingOverlays(widget)
	end

	return roots
end

local function formatStatusTag(status: FlipbookJourneys.StepStatus): (string, string)
	if status == StepStatus.Passed then
		return "PASS", "content-system-success"
	elseif status == StepStatus.Failed then
		return "FAIL", "content-system-alert"
	elseif status == StepStatus.Running then
		return "RUN", "content-emphasis"
	else
		return "STOP", "content-muted"
	end
end

local function StoryJourneysPanel(props: StoryJourneysPanelProps)
	local flipbookStore = FlipbookStoreContext.use()
	local overlayGui = useOverlay()
	local storyContainer = useSignalState(flipbookStore.story.getStoryContainer)
	local isMountedInViewport = useSignalState(flipbookStore.story.getIsMountedInViewport)
	local isPluginWidget = flipbookStore.story.getMode() == AppMode.PluginWidget
	local widget: DockWidgetPluginGui? = if isPluginWidget
		then findHostWidget(overlayGui) or findHostWidget(storyContainer)
		else nil
	local canPlay = widget ~= nil and not isMountedInViewport

	local journeyNames = useMemo(function(): { string }
		local names: { string } = {}
		for name in props.journeys do
			table.insert(names, name)
		end
		table.sort(names)
		return names
	end, { props.journeys })

	local selectedName: string?, setSelectedName = useState<<string?>>(journeyNames[1])
	local mode: PlaybackMode, setMode = useState<<PlaybackMode>>(PlaybackMode.Idle)
	local speed, setSpeed = useState(1)
	local steps, setSteps = useState<<{ StepRecord }>>({})
	local runProblem: string?, setRunProblem = useState<<string?>>(nil)
	local lastDuration: number?, setLastDuration = useState<<number?>>(nil)

	local controllerRef = useRef<<JourneyRunController?>>(nil)
	local isMountedRef = useRef(true)
	local runIdRef = useRef(0)
	local scrollingFrameRef = useRef<<ScrollingFrame?>>(nil)
	local isPinnedToBottomRef = useRef(true)
	local isAutoScrollingRef = useRef(false)

	local scrollToBottom = useCallback(function(scrollingFrame: ScrollingFrame?)
		if scrollingFrame == nil then
			return
		end
		local maxScrollY = math.max(0, scrollingFrame.AbsoluteCanvasSize.Y - scrollingFrame.AbsoluteWindowSize.Y)
		isAutoScrollingRef.current = true
		scrollingFrame.CanvasPosition = Vector2.new(scrollingFrame.CanvasPosition.X, maxScrollY)
		isAutoScrollingRef.current = false
	end, {})

	local onStepsCanvasPositionChanged = useCallback(function(scrollingFrame: ScrollingFrame)
		if isAutoScrollingRef.current then
			return
		end
		local maxScrollY = math.max(0, scrollingFrame.AbsoluteCanvasSize.Y - scrollingFrame.AbsoluteWindowSize.Y)
		isPinnedToBottomRef.current = (maxScrollY - scrollingFrame.CanvasPosition.Y) <= 24
	end, {})

	local onStepsCanvasSizeChanged = useCallback(function(scrollingFrame: ScrollingFrame)
		if isPinnedToBottomRef.current then
			scrollToBottom(scrollingFrame)
		end
	end, { scrollToBottom })

	local cancelActiveRun = useCallback(function()
		runIdRef.current += 1
		if controllerRef.current then
			controllerRef.current.cancel()
			controllerRef.current = nil
		end
	end, {})

	useEffect(function()
		isMountedRef.current = true
		return function()
			isMountedRef.current = false
			cancelActiveRun()
		end
	end, { cancelActiveRun })

	useEffect(function()
		if isMountedInViewport then
			cancelActiveRun()
			setMode(PlaybackMode.Idle)
		end
	end, { isMountedInViewport, cancelActiveRun } :: { unknown })

	useEffect(function()
		cancelActiveRun()
		setMode(PlaybackMode.Idle)
		setSteps({})
		setRunProblem(nil)
		setLastDuration(nil)
		if selectedName == nil or props.journeys[selectedName] == nil then
			setSelectedName(journeyNames[1])
		end
	end, { props.storyKey, props.journeys, journeyNames } :: { unknown })

	local startRun = useCallback(
		function(options: {
			resetFirst: boolean?,
			pauseAfterStep: number?,
		}?)
			local activeName = selectedName or journeyNames[1]
			if activeName == nil then
				return
			end
			local journey = props.journeys[activeName]
			if
				journey == nil
				or widget == nil
				or isMountedInViewport
				or flipbookStore.story.getIsMountedInViewport()
			then
				return
			end

			cancelActiveRun()
			local runId = runIdRef.current + 1
			runIdRef.current = runId

			local shouldReset = if options and options.resetFirst ~= nil then options.resetFirst else true
			local pauseAfterStep = if options then options.pauseAfterStep else nil

			setSteps({})
			setRunProblem(nil)
			setLastDuration(nil)
			setMode(PlaybackMode.Playing)
			isPinnedToBottomRef.current = true
			if scrollingFrameRef.current then
				isAutoScrollingRef.current = true
				scrollingFrameRef.current.CanvasPosition = Vector2.zero
				isAutoScrollingRef.current = false
			end

			local controller = FlipbookJourneys.createRunController({
				speed = speed,
				fastForwardUntilStep = pauseAfterStep,
				pauseAfterStep = pauseAfterStep,
				shouldCancel = flipbookStore.story.getIsMountedInViewport,
				onPauseChange = function(isPaused: boolean)
					if not isMountedRef.current or runIdRef.current ~= runId then
						return
					end
					setMode(if isPaused then PlaybackMode.Paused else PlaybackMode.Playing)
				end,
			})
			controllerRef.current = controller

			if shouldReset then
				props.onResetStory()
			end

			task.spawn(function()
				-- Wait two Heartbeats after remount so React commits the fresh Story
				-- container and Studio calculates its initial bounds.
				if shouldReset then
					RunService.Heartbeat:Wait()
					RunService.Heartbeat:Wait()
				end

				if controller.isCancelled() or not isMountedRef.current or runIdRef.current ~= runId then
					return
				end

				local result = FlipbookJourneys.runJourney(journey, {
					widget = widget,
					getRoots = function(): { Instance }
						if flipbookStore.story.getIsMountedInViewport() then
							return {}
						end
						return collectGenericSearchRoots(flipbookStore.story.getStoryContainer(), overlayGui, widget)
					end,
					controller = controller,
					setControl = function(name: string, value: unknown)
						local activeControlsStore = flipbookStore.story.getActiveControlsStore()
						if
							activeControlsStore == nil
							or props.controlsSchema == nil
							or props.controlsSchema[name] == nil
						then
							error(`Unknown Story control "{name}"`, 0)
						end
						activeControlsStore.setControl(name, value :: Storyteller.StoryControlValue)
					end,
					onStepsChanged = function(nextSteps: { StepRecord })
						if not isMountedRef.current or runIdRef.current ~= runId then
							return
						end
						setSteps(nextSteps)
					end,
				})

				if not isMountedRef.current or runIdRef.current ~= runId then
					return
				end

				if controllerRef.current == controller then
					controllerRef.current = nil
				end

				setSteps(result.steps)
				setRunProblem(result.problem)
				setLastDuration(result.duration)
				setMode(result.status)
			end)
		end,
		{
			selectedName,
			journeyNames,
			props.journeys,
			props.onResetStory,
			widget,
			isMountedInViewport,
			overlayGui,
			flipbookStore,
			speed,
			cancelActiveRun,
		} :: { unknown }
	)

	local onPlay = useCallback(function()
		startRun({ resetFirst = true })
	end, { startRun })

	local onPauseOrResume = useCallback(function()
		local controller = controllerRef.current
		if controller == nil then
			return
		end
		if controller.isPaused() then
			controller.resume()
		else
			controller.pause()
		end
	end, {})

	local onStop = useCallback(function()
		cancelActiveRun()
		setMode(PlaybackMode.Idle)
		setRunProblem(nil)
		props.onResetStory()
	end, { cancelActiveRun, props.onResetStory } :: { unknown })

	local onSelectSpeed = useCallback(function(nextSpeed: number)
		setSpeed(nextSpeed)
		if controllerRef.current then
			controllerRef.current.setSpeed(nextSpeed)
		end
	end, {})

	local onSelectJourney = useCallback(function(id: number | string)
		if mode == PlaybackMode.Playing or mode == PlaybackMode.Paused then
			return
		end
		setSelectedName(tostring(id))
		setSteps({})
		setRunProblem(nil)
		setLastDuration(nil)
		setMode(PlaybackMode.Idle)
	end, { mode })

	local isActiveRun = mode == PlaybackMode.Playing or mode == PlaybackMode.Paused
	local isLocked = isActiveRun

	local dropdownItems = useMemo(function(): { Foundation.DropdownItem }
		local items: { Foundation.DropdownItem } = {}
		for _, name in journeyNames do
			table.insert(items, {
				id = name,
				text = name,
			})
		end
		return items
	end, { journeyNames })

	local statusText = if mode == PlaybackMode.Playing
		then "Playing..."
		elseif mode == PlaybackMode.Paused then "Paused"
		elseif mode == PlaybackMode.Completed and lastDuration ~= nil then string.format(
			"Passed (%.2fs)",
			lastDuration
		)
		elseif mode == PlaybackMode.Failed then "Failed"
		else "Ready"

	local statusTag = if mode == PlaybackMode.Completed
		then "content-system-success"
		elseif mode == PlaybackMode.Failed then "content-system-alert"
		elseif mode == PlaybackMode.Playing or mode == PlaybackMode.Paused then "content-emphasis"
		else "content-muted"

	local speedButtons: { [string]: React.Node } = {}
	for index, option in SPEED_OPTIONS do
		local label = if option == 1 then "1x" else `{option}x`
		speedButtons[`Speed_{index}`] = e(Button, {
			LayoutOrder = index,
			text = label,
			size = Foundation.Enums.ButtonSize.Small,
			variant = if speed == option
				then Foundation.Enums.ButtonVariant.Emphasis
				else Foundation.Enums.ButtonVariant.Subtle,
			onActivated = function()
				onSelectSpeed(option)
			end,
		})
	end

	local hasStepProblem = false
	local stepRows: { [string]: React.Node } = {}
	for index, step in steps do
		if step.problem ~= nil then
			hasStepProblem = true
		end
		local tagText, tagStyle = formatStatusTag(step.status)
		stepRows[`Step_{step.index}`] = e(View, {
			LayoutOrder = index,
			tag = "auto-y col size-full-0",
		}, {
			Row = e(View, {
				LayoutOrder = 1,
				tag = "auto-y align-y-center gap-medium padding-left-medium padding-right-xlarge padding-y-small row size-full-0",
			}, {
				Status = e(Text, {
					LayoutOrder = 1,
					Size = UDim2.fromOffset(40, 0),
					Text = tagText,
					tag = `auto-y text-align-x-left text-caption-medium {tagStyle}`,
				}),

				Label = e(Text, {
					LayoutOrder = 2,
					Text = `{step.index}. {step.label}`,
					tag = "auto-y content-emphasis fill text-align-x-left text-body-small text-truncate-end",
				}),

				Duration = e(Text, {
					LayoutOrder = 3,
					Size = UDim2.fromOffset(48, 0),
					Text = string.format("%.2fs", step.duration),
					tag = "auto-y content-muted text-align-x-right text-caption-small",
				}),

				PlayToHere = not isActiveRun and canPlay and e(Button, {
					LayoutOrder = 4,
					text = "To here",
					size = Foundation.Enums.ButtonSize.XSmall,
					variant = Foundation.Enums.ButtonVariant.Subtle,
					onActivated = function()
						startRun({
							resetFirst = true,
							pauseAfterStep = step.index,
						})
					end,
				}),
			}),

			Problem = step.problem ~= nil and e(View, {
				LayoutOrder = 2,
				tag = "auto-y padding-x-medium padding-bottom-small size-full-0",
			}, {
				Message = e(Text, {
					Text = step.problem,
					tag = "auto-y content-system-alert size-full-0 text-align-x-left text-caption-small text-wrap",
				}),
			}),

			Divider = index < #steps and e(Divider, {
				LayoutOrder = 3,
			}),
		})
	end

	return e(View, {
		tag = "bg-surface-100 col size-full",
	}, {
		Toolbar = e(View, {
			LayoutOrder = 1,
			tag = "auto-y align-y-center gap-medium padding-x-medium padding-y-medium row size-full-0",
		}, {
			JourneyPicker = if #journeyNames > 1
				then e(Foundation.Dropdown.Root, {
					LayoutOrder = 1,
					size = Foundation.Enums.InputSize.Small,
					label = "",
					width = UDim.new(0, 180),
					value = selectedName,
					isDisabled = isLocked,
					items = dropdownItems,
					onItemChanged = onSelectJourney,
				})
				else e(Text, {
					LayoutOrder = 1,
					Text = selectedName or "",
					tag = "auto-xy content-emphasis text-title-small",
				}),

			Play = not isActiveRun and e(Button, {
				LayoutOrder = 2,
				text = if mode == PlaybackMode.Completed or mode == PlaybackMode.Failed then "Replay" else "Play",
				size = Foundation.Enums.ButtonSize.Small,
				variant = Foundation.Enums.ButtonVariant.Emphasis,
				isDisabled = not canPlay or selectedName == nil,
				onActivated = onPlay,
			}),

			PauseResume = isActiveRun and e(Button, {
				LayoutOrder = 2,
				text = if mode == PlaybackMode.Paused then "Resume" else "Pause",
				size = Foundation.Enums.ButtonSize.Small,
				variant = Foundation.Enums.ButtonVariant.Emphasis,
				onActivated = onPauseOrResume,
			}),

			Stop = isActiveRun and e(Button, {
				LayoutOrder = 3,
				text = "Stop",
				size = Foundation.Enums.ButtonSize.Small,
				variant = Foundation.Enums.ButtonVariant.Standard,
				onActivated = onStop,
			}),

			SpeedDivider = e(View, {
				LayoutOrder = 4,
				tag = "auto-x size-0-600",
			}, {
				Line = e(Divider, {
					orientation = Foundation.Enums.DividerOrientation.Vertical,
				}),
			}),

			SpeedGroup = e(View, {
				LayoutOrder = 5,
				tag = "auto-xy align-y-center gap-small row",
			}, speedButtons),

			Status = e(Text, {
				LayoutOrder = 6,
				Text = statusText,
				tag = `auto-y fill text-align-x-right text-caption-medium {statusTag}`,
			}),
		}),

		ToolbarDivider = e(Divider, {
			LayoutOrder = 2,
		}),

		Content = e(ScrollView, {
			LayoutOrder = 3,
			scrollingFrameRef = scrollingFrameRef,
			onCanvasPositionChanged = onStepsCanvasPositionChanged,
			onAbsoluteCanvasSizeChanged = onStepsCanvasSizeChanged,
			scroll = {
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(0, 0),
				ScrollingDirection = Enum.ScrollingDirection.Y,
			},
			layout = {
				FillDirection = Enum.FillDirection.Vertical,
			},
			tag = "col shrink size-full",
		}, {
			UnsupportedNote = not canPlay and e(View, {
				LayoutOrder = 1,
				tag = "auto-y padding-medium size-full-0",
			}, {
				Label = e(Text, {
					Text = if isMountedInViewport
						then "Journey playback is unavailable while Preview in Viewport is active."
						else "Journey playback uses Studio virtual input and is available inside the Flipbook plugin widget.",
					tag = "auto-y content-muted size-full-0 text-align-x-left text-body-small text-wrap",
				}),
			}),

			EmptyPrompt = canPlay and #steps == 0 and runProblem == nil and e(View, {
				LayoutOrder = 1,
				tag = "auto-y padding-medium size-full-0",
			}, {
				Label = e(Text, {
					Text = if selectedName
						then `Press Play to run "{selectedName}". Steps appear here live as they execute.`
						else "No journeys defined on this Story.",
					tag = "auto-y content-muted size-full-0 text-align-x-left text-body-small text-wrap",
				}),
			}),

			Steps = e(React.Fragment, nil, stepRows),

			RunProblem = runProblem ~= nil and not hasStepProblem and e(View, {
				LayoutOrder = #steps + 2,
				tag = "auto-y padding-medium size-full-0",
			}, {
				Label = e(Text, {
					Text = runProblem,
					tag = "auto-y content-system-alert size-full-0 text-align-x-left text-body-small text-wrap",
				}),
			}),
		}),
	})
end

return React.memo(StoryJourneysPanel)

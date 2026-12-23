local RunService = game:GetService("RunService")

local PlaybackMode = require("@root/runner/PlaybackMode")
local createRunController = require("@root/runner/createRunController")
local runJourney = require("@root/runner/runJourney")
local types = require("@root/runner/types")

type Journey = types.Journey
type JourneyPlayer = types.JourneyPlayer
type JourneyPlayerOptions = types.JourneyPlayerOptions
type JourneyPlayerPlayOptions = types.JourneyPlayerPlayOptions
type JourneyPlayerState = types.JourneyPlayerState
type JourneyRunController = types.JourneyRunController
type PlaybackMode = types.PlaybackMode
type StepRecord = types.StepRecord

--[[
	Manages interactive playback of Story journeys: running a journey in a
	spawned task, pausing and resuming, changing playback speed, and ignoring
	updates or completion results once a run is superseded or the player is
	destroyed.

	Teardown methods clear different subsets of state for the UI: `stop` ends
	the active run, clears any error, keeps the recorded steps, and optionally
	resets the Story; `cancel` ends the run and returns to `Idle` without
	clearing recorded steps or errors; `reset` ends the run and clears all
	recorded steps, errors, and duration.
]]
local function createJourneyPlayer(options: JourneyPlayerOptions?): JourneyPlayer
	local onStateChange = if options then options.onStateChange else nil

	local mode: PlaybackMode = PlaybackMode.Idle
	local speed = if options and options.speed and options.speed > 0 then options.speed else 1
	local steps: { StepRecord } = {}
	local problem: string? = nil
	local duration: number? = nil

	local activeController: JourneyRunController? = nil
	local activeRunId = 0
	local destroyed = false

	local function getState(): JourneyPlayerState
		return {
			mode = mode,
			speed = speed,
			steps = steps,
			problem = problem,
			duration = duration,
		}
	end

	local function emit()
		if destroyed or onStateChange == nil then
			return
		end
		onStateChange(getState())
	end

	local function cancelActiveRun()
		activeRunId += 1
		if activeController then
			activeController.cancel()
			activeController = nil
		end
	end

	local function play(journey: Journey, playOptions: JourneyPlayerPlayOptions)
		if destroyed then
			return
		end

		cancelActiveRun()
		local runId = activeRunId

		mode = PlaybackMode.Playing
		steps = {}
		problem = nil
		duration = nil
		emit()

		local controller = createRunController({
			speed = speed,
			fastForwardUntilStep = playOptions.pauseAfterStep,
			pauseAfterStep = playOptions.pauseAfterStep,
			shouldCancel = playOptions.shouldCancel,
			onPauseChange = function(isPaused: boolean)
				if destroyed or activeRunId ~= runId then
					return
				end
				mode = if isPaused then PlaybackMode.Paused else PlaybackMode.Playing
				emit()
			end,
		})
		activeController = controller

		if playOptions.resetStory then
			playOptions.resetStory()
		end

		task.spawn(function()
			-- Wait two Heartbeats after resetting: one for the remounted Story
			-- to commit, and a second for Studio to compute its layout bounds.
			if playOptions.resetStory then
				RunService.Heartbeat:Wait()
				RunService.Heartbeat:Wait()
			end

			if destroyed or controller.isCancelled() or activeRunId ~= runId then
				return
			end

			local result = runJourney(journey, {
				widget = playOptions.widget,
				getRoots = playOptions.getRoots,
				controller = controller,
				setControl = playOptions.setControl,
				onStepsChanged = function(nextSteps: { StepRecord })
					if destroyed or activeRunId ~= runId then
						return
					end
					steps = nextSteps
					emit()
				end,
			})

			if destroyed or activeRunId ~= runId then
				return
			end

			if activeController == controller then
				activeController = nil
			end

			steps = result.steps
			problem = result.problem
			duration = result.duration
			mode = result.status
			emit()
		end)
	end

	local function pauseOrResume()
		if destroyed or activeController == nil then
			return
		end
		if activeController.isPaused() then
			activeController.resume()
		else
			activeController.pause()
		end
	end

	local function stop(resetStory: (() -> ())?)
		if destroyed then
			return
		end
		cancelActiveRun()
		mode = PlaybackMode.Idle
		problem = nil
		emit()
		if resetStory then
			resetStory()
		end
	end

	local function cancel()
		local wasActive = activeController ~= nil
		cancelActiveRun()
		if wasActive or mode ~= PlaybackMode.Idle then
			mode = PlaybackMode.Idle
			emit()
		end
	end

	local function reset()
		local hadState = activeController ~= nil
			or mode ~= PlaybackMode.Idle
			or #steps > 0
			or problem ~= nil
			or duration ~= nil
		cancelActiveRun()
		mode = PlaybackMode.Idle
		steps = {}
		problem = nil
		duration = nil
		if hadState then
			emit()
		end
	end

	local function setSpeed(nextSpeed: number)
		if destroyed or nextSpeed <= 0 or nextSpeed == speed then
			return
		end
		speed = nextSpeed
		if activeController then
			activeController.setSpeed(nextSpeed)
		end
		emit()
	end

	local function destroy()
		destroyed = true
		cancelActiveRun()
	end

	return {
		getState = getState,
		play = play,
		pauseOrResume = pauseOrResume,
		stop = stop,
		cancel = cancel,
		reset = reset,
		setSpeed = setSpeed,
		destroy = destroy,
	}
end

return createJourneyPlayer

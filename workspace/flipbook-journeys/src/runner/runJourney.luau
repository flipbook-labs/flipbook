local PlaybackMode = require("@root/runner/PlaybackMode")
local createJourneyContext = require("@root/runner/createJourneyContext")
local normalizeJourney = require("@root/runner/normalizeJourney")
local types = require("@root/runner/types")

type Journey = types.Journey
type JourneyRunOptions = types.JourneyRunOptions
type JourneyRunResult = types.JourneyRunResult

local function runJourney(journey: Journey, options: JourneyRunOptions): JourneyRunResult
	local normalized = normalizeJourney(journey)
	local startedAt = os.clock()

	local created = createJourneyContext({
		widget = options.widget,
		getRoots = options.getRoots,
		actions = normalized.actions,
		controller = options.controller,
		fastForward = options.fastForward,
		settleAfterInput = options.settleAfterInput,
		waitTimeout = options.waitTimeout,
		settleSeconds = options.settleSeconds,
		settleTimeout = options.settleTimeout,
		setControl = options.setControl,
		wrapFrame = options.wrapFrame,
		onStepsChanged = options.onStepsChanged,
	})

	local ok, err = pcall(function()
		if normalized.startTime > 0 then
			created.waitRelative(normalized.startTime)
		end
		normalized.play(created.context)
	end)

	local duration = os.clock() - startedAt
	local steps = created.getSteps()

	if not ok then
		if err == created.CANCELLED_SENTINEL then
			return {
				status = PlaybackMode.Idle,
				steps = steps,
				problem = nil,
				duration = duration,
			}
		end

		return {
			status = PlaybackMode.Failed,
			steps = steps,
			problem = tostring(err),
			duration = duration,
		}
	end

	return {
		status = PlaybackMode.Completed,
		steps = steps,
		problem = nil,
		duration = duration,
	}
end

return runJourney

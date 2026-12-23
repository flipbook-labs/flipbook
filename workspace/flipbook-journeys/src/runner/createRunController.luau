local types = require("@root/runner/types")

type JourneyRunController = types.JourneyRunController
type RunControllerOptions = types.RunControllerOptions

local function createRunController(options: RunControllerOptions?): JourneyRunController
	local speed = if options and options.speed and options.speed > 0 then options.speed else 1
	local alwaysFastForward = if options and options.fastForward then true else false
	local fastForwardUntilStep = if options then options.fastForwardUntilStep else nil
	local pauseAfterStep = if options then options.pauseAfterStep else nil
	local shouldCancel = if options then options.shouldCancel else nil
	local onPauseChange = if options then options.onPauseChange else nil

	local isPaused = false
	local isCancelled = false

	local function setPaused(nextPaused: boolean)
		if isPaused == nextPaused then
			return
		end
		isPaused = nextPaused
		if onPauseChange then
			onPauseChange(isPaused)
		end
	end

	return {
		pause = function()
			if not isCancelled then
				setPaused(true)
			end
		end,

		resume = function()
			if not isCancelled then
				setPaused(false)
			end
		end,

		cancel = function()
			isCancelled = true
			setPaused(false)
		end,

		setSpeed = function(nextSpeed: number)
			if nextSpeed > 0 then
				speed = nextSpeed
			end
		end,

		getSpeed = function(): number
			return speed
		end,

		isPaused = function(): boolean
			return isPaused
		end,

		isCancelled = function(): boolean
			if not isCancelled and shouldCancel ~= nil and shouldCancel() then
				isCancelled = true
				setPaused(false)
			end
			return isCancelled
		end,

		isFastForwarding = function(stepIndex: number): boolean
			if alwaysFastForward then
				return true
			end
			if fastForwardUntilStep ~= nil and stepIndex <= fastForwardUntilStep then
				return true
			end
			return false
		end,

		shouldPauseAfter = function(stepIndex: number): boolean
			return pauseAfterStep ~= nil and stepIndex == pauseAfterStep
		end,

		clearPauseTarget = function()
			pauseAfterStep = nil
			fastForwardUntilStep = nil
		end,
	}
end

return createRunController

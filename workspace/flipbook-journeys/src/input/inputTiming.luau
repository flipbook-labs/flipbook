local RunService = game:GetService("RunService")

--[[
	Pauses between synthetic input events, in seconds. Studio needs a short gap
	between events to dispatch each one reliably.

	`scale` adjusts these gaps for playback speed while clamping to minimum
	floors so fast-forwarding or high playback speeds stay deterministic.
]]
local inputTiming = {
	move = 0.1,
	press = 0.08,
	release = 0.15,
	key = 0.03,

	minMove = 0.03,
	minPress = 0.03,
	minRelease = 0.05,
	minKey = 0.02,
}

function inputTiming.forSpeed(
	speed: number?,
	isFastForward: boolean?
): {
	move: number,
	press: number,
	release: number,
	key: number,
}
	if isFastForward then
		return {
			move = inputTiming.minMove,
			press = inputTiming.minPress,
			release = inputTiming.minRelease,
			key = inputTiming.minKey,
		}
	end

	local factor = if speed and speed > 0 then speed else 1
	return {
		move = math.max(inputTiming.minMove, inputTiming.move / factor),
		press = math.max(inputTiming.minPress, inputTiming.press / factor),
		release = math.max(inputTiming.minRelease, inputTiming.release / factor),
		key = math.max(inputTiming.minKey, inputTiming.key / factor),
	}
end

--[[
	Waits `seconds` in Heartbeat slices so cancellation aborts on the next frame
	instead of blocking until a full `task.wait` finishes. Returns `false` if
	cancelled before the wait completes.
]]
function inputTiming.waitAsync(seconds: number, isCancelled: (() -> boolean)?): boolean
	if isCancelled and isCancelled() then
		return false
	end
	if seconds <= 0 then
		return true
	end

	local elapsed = 0
	while elapsed < seconds do
		elapsed += RunService.Heartbeat:Wait()
		if isCancelled and isCancelled() then
			return false
		end
	end
	return true
end

return inputTiming

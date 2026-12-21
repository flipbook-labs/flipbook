export type InputTiming = {
	move: number,
	press: number,
	release: number,
	key: number,
}

-- Studio needs a small gap between virtual input events so hover, press, and
-- release dispatch across frames. Floor clamps keep fast-forward playback
-- deterministic without dropping clicks.
local BASE_TIMING: InputTiming = table.freeze({
	move = 0.1,
	press = 0.08,
	release = 0.15,
	key = 0.03,
})

local MIN_TIMING: InputTiming = table.freeze({
	move = 0.025,
	press = 0.025,
	release = 0.04,
	key = 0.012,
})

local function getInputTiming(speedMultiplier: number, isFastForward: boolean): InputTiming
	if isFastForward then
		return MIN_TIMING
	end

	local clampedSpeed = math.max(speedMultiplier, 0.1)
	local scale = 1 / clampedSpeed

	return {
		move = math.max(MIN_TIMING.move, BASE_TIMING.move * scale),
		press = math.max(MIN_TIMING.press, BASE_TIMING.press * scale),
		release = math.max(MIN_TIMING.release, BASE_TIMING.release * scale),
		key = math.max(MIN_TIMING.key, BASE_TIMING.key * scale),
	}
end

return {
	BASE = BASE_TIMING,
	MIN = MIN_TIMING,
	getInputTiming = getInputTiming,
}

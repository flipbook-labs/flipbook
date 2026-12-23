--[[
	The pauses the Studio input helpers leave between input events, in seconds.
	Studio needs a moment between events to dispatch each one. These gaps
	worked for every Studio spec in Studio 0.751.

	Every helper reads its pauses from here, so a journey's whole pace can be
	changed in one place.
]]
local inputTiming = {
	-- After moving the mouse, before pressing, so the target sees a hover first.
	move = 0.1,
	-- Between pressing and releasing a mouse button.
	press = 0.08,
	-- After releasing, so the click's effects start before the next step.
	release = 0.15,
	-- Between key events, and after sending typed text.
	key = 0.03,
}

return inputTiming

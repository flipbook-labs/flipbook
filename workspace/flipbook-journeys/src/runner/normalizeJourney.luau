local types = require("@root/runner/types")

type Journey = types.Journey
type JourneyAction = types.JourneyAction
type JourneyConfig = types.JourneyConfig
type NormalizedJourney = types.NormalizedJourney

local function normalizeJourney(journey: Journey): NormalizedJourney
	if typeof(journey) == "function" then
		return {
			startTime = 0,
			actions = {},
			play = journey,
		}
	end

	local config = journey :: JourneyConfig
	assert(typeof(config.play) == "function", "Journey definition must include a `play(j)` function")

	local startTime = if config.startTime ~= nil then math.max(0, config.startTime) else 0
	local actions: { [string]: JourneyAction } = if config.actions ~= nil then config.actions else {}

	return {
		startTime = startTime,
		actions = actions,
		play = config.play,
	}
end

return normalizeJourney

export type PlaybackMode = "Idle" | "Playing" | "Paused" | "Completed" | "Failed"

local PlaybackMode = table.freeze({
	Idle = "Idle" :: "Idle",
	Playing = "Playing" :: "Playing",
	Paused = "Paused" :: "Paused",
	Completed = "Completed" :: "Completed",
	Failed = "Failed" :: "Failed",
})

return PlaybackMode

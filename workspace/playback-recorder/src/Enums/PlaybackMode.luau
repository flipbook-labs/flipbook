export type PlaybackMode = "edit" | "playing" | "paused" | "recording"

return table.freeze({
	Edit = "edit" :: "edit",
	Playing = "playing" :: "playing",
	Paused = "paused" :: "paused",
	Recording = "recording" :: "recording",
})

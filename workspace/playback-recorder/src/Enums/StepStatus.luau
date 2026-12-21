export type StepStatus = "idle" | "running" | "passed" | "failed"

return table.freeze({
	Idle = "idle" :: "idle",
	Running = "running" :: "running",
	Passed = "passed" :: "passed",
	Failed = "failed" :: "failed",
})

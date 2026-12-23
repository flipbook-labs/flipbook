export type StepStatus = "Running" | "Passed" | "Failed" | "Cancelled"

local StepStatus = table.freeze({
	Running = "Running" :: "Running",
	Passed = "Passed" :: "Passed",
	Failed = "Failed" :: "Failed",
	Cancelled = "Cancelled" :: "Cancelled",
})

return StepStatus

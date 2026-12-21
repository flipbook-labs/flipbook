export type StepKind = "click" | "type" | "assertVisible" | "assertGone" | "action"

return table.freeze({
	Click = "click" :: "click",
	Type = "type" :: "type",
	AssertVisible = "assertVisible" :: "assertVisible",
	AssertGone = "assertGone" :: "assertGone",
	Action = "action" :: "action",
})

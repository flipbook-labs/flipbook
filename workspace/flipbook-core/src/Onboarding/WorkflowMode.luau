export type WorkflowMode = "Studio" | "Rojo"

local WorkflowMode = table.freeze({
	Studio = "Studio" :: "Studio",
	Rojo = "Rojo" :: "Rojo",
})

return WorkflowMode

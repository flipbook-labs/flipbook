export type UiFramework = "Plain" | "React" | "Fusion" | "Vide" | "Roact" | "Iris"

local UiFramework = table.freeze({
	Plain = "Plain" :: "Plain",
	React = "React" :: "React",
	Fusion = "Fusion" :: "Fusion",
	Vide = "Vide" :: "Vide",
	Roact = "Roact" :: "Roact",
	Iris = "Iris" :: "Iris",
})

return UiFramework

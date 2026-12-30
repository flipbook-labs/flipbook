export type WayfindingTargetKind = "Story" | "ControlsTab" | "ThemeSettings" | "JourneysTab" | "Settings"

local WayfindingTargetKind = table.freeze({
	Story = "Story" :: "Story",
	ControlsTab = "ControlsTab" :: "ControlsTab",
	ThemeSettings = "ThemeSettings" :: "ThemeSettings",
	JourneysTab = "JourneysTab" :: "JourneysTab",
	Settings = "Settings" :: "Settings",
})

return WayfindingTargetKind

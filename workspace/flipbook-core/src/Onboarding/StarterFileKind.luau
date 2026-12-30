export type StarterFileKind = "Storybook" | "Component" | "Story"

local StarterFileKind = table.freeze({
	Storybook = "Storybook" :: "Storybook",
	Component = "Component" :: "Component",
	Story = "Story" :: "Story",
})

return StarterFileKind

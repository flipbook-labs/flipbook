export type StorySelectionKind = "None" | "Story" | "VirtualStory" | "UnavailableStorybook"

return table.freeze({
	None = "None" :: "None",
	Story = "Story" :: "Story",
	VirtualStory = "VirtualStory" :: "VirtualStory",
	UnavailableStorybook = "UnavailableStorybook" :: "UnavailableStorybook",
})

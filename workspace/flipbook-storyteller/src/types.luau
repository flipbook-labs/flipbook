local Storyteller = require("@pkg/Storyteller")

type LoadedStorybook = Storyteller.LoadedStorybook
type StoryControls = Storyteller.StoryControls
type UnavailableStorybook = Storyteller.UnavailableStorybook

export type StoryControlValue = Storyteller.StoryControlValue | { Storyteller.StoryControlValue }

export type StoryControlsStore = {
	getControlValue: (key: string) -> () -> StoryControlValue?,
	setControl: (key: string, value: StoryControlValue?) -> (),
	resetControls: () -> (),
	getControls: () -> StoryControls,
}

export type DiscoverySnapshot = {
	available: { LoadedStorybook },
	unavailable: { UnavailableStorybook },
	orphanedStories: { ModuleScript },
}

export type DiscoveryCallbacks = {
	onAvailableAdded: (storybook: LoadedStorybook) -> (),
	onAvailableUpdated: (storybook: LoadedStorybook) -> (),
	onAvailableRemoved: (source: Instance) -> (),
	onUnavailableAdded: (storybook: UnavailableStorybook) -> (),
	onUnavailableRemoved: (source: Instance) -> (),
	onOrphanAdded: (storyModule: ModuleScript) -> (),
	onOrphanRemoved: (storyModule: ModuleScript) -> (),
}

export type StorybookDiscoveryReconciler = {
	reconcile: (snapshot: DiscoverySnapshot) -> (),
	getAvailableStorybook: (source: Instance) -> LoadedStorybook?,
	getUnavailableStorybook: (source: Instance) -> UnavailableStorybook?,
	destroy: () -> (),
}

return nil

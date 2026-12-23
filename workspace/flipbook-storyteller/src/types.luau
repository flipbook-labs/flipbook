local Storyteller = require("@pkg/Storyteller")

type StoryControls = Storyteller.StoryControls

export type StoryControlValue = Storyteller.StoryControlValue | { Storyteller.StoryControlValue }

export type StoryControlsStore = {
	getControlValue: (key: string) -> () -> StoryControlValue?,
	setControl: (key: string, value: StoryControlValue?) -> (),
	resetControls: () -> (),
	getControls: () -> StoryControls,
}

return nil

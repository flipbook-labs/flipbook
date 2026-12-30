local FlipbookRuntime = require("@workspace/flipbook-runtime/src")
local Foundation = require("@rbxpkg/Foundation")
local Storyteller = require("@pkg/Storyteller")

local QuickstartTypes = require("@root/Quickstart/types")
local useColorMode = require("@root/Common/useColorMode")

type ColorMode = useColorMode.ColorMode
type Pluginlike = FlipbookRuntime.Pluginlike
type VirtualStoryDefinition = QuickstartTypes.VirtualStoryDefinition

export type SelectedStory = {
	kind: "Story",
	storyModule: ModuleScript,
	storybook: Storyteller.LoadedStorybook,
}

export type SelectedVirtualStory = {
	kind: "VirtualStory",
	story: VirtualStoryDefinition,
}

export type StorySelection = { kind: "None" } | SelectedStory | SelectedVirtualStory | {
	kind: "UnavailableStorybook",
	unavailableStorybook: Storyteller.UnavailableStorybook,
}

export type ExtraStoryProps = {
	colorMode: ColorMode,
	themeName: Foundation.ThemeName,
	-- Deprecated. Use `colorMode` instead.
	theme: ColorMode,
	locale: string,

	-- TODO: Make these reequired in the future. Only reason they're not is
	-- because we'll need to massage the types in StoryPreview to clear the nil
	-- value. And I didn't want to do that yet
	plugin: Pluginlike?,
	widget: GuiBase2d?,
}

return nil

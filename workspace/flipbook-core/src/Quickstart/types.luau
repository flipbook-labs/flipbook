local FlipbookJourneys = require("@workspace/flipbook-journeys/src")
local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")
local Storyteller = require("@pkg/Storyteller")

local useColorMode = require("@root/Common/useColorMode")

export type VirtualStoryRenderProps = {
	controls: { [string]: unknown },
	colorMode: useColorMode.ColorMode,
	themeName: Foundation.ThemeName,
}

export type VirtualStoryDefinition = {
	id: string,
	name: string,
	summary: string,
	controls: Storyteller.StoryControlsSchema?,
	journeys: FlipbookJourneys.StoryJourneys?,
	render: (props: VirtualStoryRenderProps) -> React.Node,
}

return nil

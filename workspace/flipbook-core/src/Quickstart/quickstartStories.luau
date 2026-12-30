local controlsStory = require("@root/Quickstart/controlsStory")
local journeysStory = require("@root/Quickstart/journeysStory")
local themingStory = require("@root/Quickstart/themingStory")
local types = require("@root/Quickstart/types")

type VirtualStoryDefinition = types.VirtualStoryDefinition

local STORIES: { VirtualStoryDefinition } = {
	controlsStory,
	themingStory,
	journeysStory,
}

local STORIES_BY_ID: { [string]: VirtualStoryDefinition } = {}
for _, story in STORIES do
	STORIES_BY_ID[story.id] = story
end

local function getById(id: string): VirtualStoryDefinition?
	return STORIES_BY_ID[id]
end

local function getFirst(): VirtualStoryDefinition
	return STORIES[1]
end

return {
	list = STORIES,
	getById = getById,
	getFirst = getFirst,
}

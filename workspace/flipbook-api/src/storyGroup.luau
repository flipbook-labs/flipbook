local types = require("./types")

type StoryGroup<T> = types.StoryGroup<T>

local function storyGroup<T>(definition: StoryGroup<T>): StoryGroup<T>
	return definition
end

return storyGroup

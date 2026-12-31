local types = require("./types")

type StoryGroup<T, Controls> = types.StoryGroup<T, Controls>

local function storyGroup<T, Controls>(definition: StoryGroup<T, Controls>): StoryGroup<T, Controls>
	return definition
end

return storyGroup

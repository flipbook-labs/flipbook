local types = require("./types")

type Story<T, Controls> = types.Story<T, Controls>

local function story<T, Controls>(definition: Story<T, Controls>): Story<T, Controls>
	return definition
end

return story

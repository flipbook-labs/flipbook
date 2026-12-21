local types = require("./types")

type Story<T> = types.Story<T>

local function story<T>(definition: Story<T>): Story<T>
	return definition
end

return story

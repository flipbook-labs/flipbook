local Charm = require("@pkg/Charm")

local createAchievementsStore = require("@root/Wayfinding/createAchievementsStore")

-- Initialize eagerly at module level so createPluginSettingsStore's internal
-- Charm.effect is a top-level effect rather than nested inside a computed.
local get = Charm.signal(createAchievementsStore())

return {
	get = get,
}

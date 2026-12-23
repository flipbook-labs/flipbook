local types = require("@root/types")

type BuildInfo = types.BuildInfo

local function getBuildInfo(): BuildInfo
	return {
		version = _G.BUILD_VERSION,
		channel = _G.BUILD_CHANNEL,
		hash = _G.BUILD_HASH,
		target = _G.BUILD_TARGET,
	}
end

return getBuildInfo

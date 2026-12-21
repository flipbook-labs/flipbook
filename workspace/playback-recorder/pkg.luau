local root = require("../../pkg")

return {
	package = {
		name = "PlaybackRecorder",
		version = root.package.metadata.version,
		files = root.package.metadata.memberFiles,
	},
}

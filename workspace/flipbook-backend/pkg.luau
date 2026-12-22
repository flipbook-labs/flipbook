local root = require("../../pkg")

return {
	package = {
		name = "FlipbookBackend",
		version = root.package.metadata.version,
		files = root.package.metadata.memberFiles,
	},
}

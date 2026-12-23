local root = require("../../pkg")

return {
	package = {
		name = "FlipbookStoryteller",
		version = root.package.metadata.version,
		files = root.package.metadata.memberFiles,
	},
}

local root = require("../../pkg")

return {
	package = {
		name = "FlipbookStorage",
		version = root.package.metadata.version,
		files = root.package.metadata.memberFiles,
	},
}

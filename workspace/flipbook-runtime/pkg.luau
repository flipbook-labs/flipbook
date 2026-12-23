local root = require("../../pkg")

return {
	package = {
		name = "FlipbookRuntime",
		version = root.package.metadata.version,
		files = root.package.metadata.memberFiles,
	},
}

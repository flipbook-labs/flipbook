local root = require("../../pkg")

return {
	package = {
		name = "FlipbookHttp",
		version = root.package.metadata.version,
		files = root.package.metadata.memberFiles,
	},
}

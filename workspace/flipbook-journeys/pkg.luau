local root = require("../../pkg")

return {
	package = {
		name = "FlipbookJourneys",
		version = root.package.metadata.version,
		files = root.package.metadata.memberFiles,
	},
}

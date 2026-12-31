-- The root has no name or version, which makes it a virtual package: it
-- isn't a package itself, and its path dependencies are the workspace
-- members. Members in `dependencies` ship with the plugin. Members in
-- `dev_dependencies` only exist for development, so production builds prune
-- them. The other dependencies are tooling for the `.lute` scripts.

-- Files that production builds leave out of the workspace members. The build
-- prunes them with these patterns, and each member's `files` excludes them too.
local PRUNED_FILES = {
	"*.spec.lua*",
	"*.journey.lua*",
	"*.story.lua*",
	"*.storybook.lua*",
	"jest.config.lua*",
}

-- A member's package is its `src` folder without the pruned files. `files`
-- uses gitignore-style patterns, and a `!` pattern excludes what it matches.
local memberFiles = { "src/**" }
for _, pattern in PRUNED_FILES do
	table.insert(memberFiles, `!{pattern}`)
end

return {
	package = {
		-- A package can keep any data it wants in `metadata`. Each member's
		-- `pkg.luau` reads its version and files from this one, so they stay the
		-- same across members. The version can't be a field of the root itself,
		-- because then the root wouldn't be virtual.
		metadata = {
			-- Flipbook's version. changewrite bumps it here along with the other
			-- manifests listed in `changewrite.luau`.
			version = "2.9.0",
			memberFiles = memberFiles,
			prunedFiles = PRUNED_FILES,
		},
		dependencies = {
			["flipbook-agents"] = { sourceKind = "path", source = "./workspace/flipbook-agents" },
			["flipbook-core"] = { sourceKind = "path", source = "./workspace/flipbook-core" },
			["flipbook-http"] = { sourceKind = "path", source = "./workspace/flipbook-http" },
			["flipbook-journeys"] = { sourceKind = "path", source = "./workspace/flipbook-journeys" },
			["flipbook-next"] = { sourceKind = "path", source = "./workspace/flipbook-next" },
			["flipbook-runtime"] = { sourceKind = "path", source = "./workspace/flipbook-runtime" },
			["flipbook-storage"] = { sourceKind = "path", source = "./workspace/flipbook-storage" },
			["flipbook-storyteller"] = { sourceKind = "path", source = "./workspace/flipbook-storyteller" },
			["flipbook-telemetry"] = { sourceKind = "path", source = "./workspace/flipbook-telemetry" },

			batteries = {
				rev = "v1.0.1-nightly.20261219",
				sourceKind = "github",
				source = "https://github.com/luau-lang/lute",
				target = "batteries",
			},
			["flipbook-batteries"] = {
				rev = "v0.14.0",
				sourceKind = "github",
				source = "https://github.com/flipbook-labs/flipbook-batteries",
			},
			["open-cloud-assets"] = {
				rev = "v0.2.0",
				sourceKind = "github",
				source = "https://github.com/flipbook-labs/open-cloud",
				target = "workspace/assets",
			},
			["open-cloud-luau-execution"] = {
				rev = "v0.2.0",
				sourceKind = "github",
				source = "https://github.com/flipbook-labs/open-cloud",
				target = "workspace/luau-execution",
			},
			["openapi-lute-transport"] = {
				rev = "v0.1.0",
				sourceKind = "github",
				source = "https://github.com/flipbook-labs/openapi-luau",
				target = "workspace/openapi-lute-transport",
			},
		},
		dev_dependencies = {
			["code-samples"] = { sourceKind = "path", source = "./workspace/code-samples" },
			example = { sourceKind = "path", source = "./workspace/example" },
			["flipbook-api"] = { sourceKind = "path", source = "./workspace/flipbook-api" },
			template = { sourceKind = "path", source = "./workspace/template" },
			["test-runner"] = { sourceKind = "path", source = "./workspace/test-runner" },

			["agent-skills"] = {
				rev = "v0.10.1",
				sourceKind = "github",
				source = "https://github.com/flipbook-labs/agent-skills",
			},
			["code-quality"] = {
				rev = "v0.11.0",
				sourceKind = "github",
				source = "https://github.com/flipbook-labs/code-quality",
				target = "workspace/code-quality",
			},
		},
	},
}

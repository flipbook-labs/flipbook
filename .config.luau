return {
	luau = {
		languagemode = "strict",
		aliases = {
			lint = "~/.lute/typedefs/1.0.1/lint",
			lpm = "./.lpm",
			lute = "~/.lute/typedefs/1.0.1/lute",
			std = "~/.lute/typedefs/1.0.1/std",
			pkg = "./Packages",
			rbxpkg = "./RobloxPackages",
			repo = ".",
			scripts = "./.lute",
			workspace = "./workspace",
		},
	},
	lute = {
		lint = {
			ruleconfigs = {
				-- Flipbook reads build globals like `_G.BUILD_CHANNEL` and sets
				-- `_G.__DEV__` on purpose.
				global_usage = { off = true },
				if_same_then_else = { off = false },
				-- Flipbook runs as a Roblox Studio plugin, so PluginSecurity APIs
				-- such as Selection, Studio.Theme, and Plugin are available.
				restricted_security = { options = { context = "plugin" } },
			},
		},
	},
}

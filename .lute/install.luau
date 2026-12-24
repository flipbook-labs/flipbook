local fs = require("@std/fs")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")

local getDescendants = require("@scripts/lib/getDescendants")

local project = require("@repo/project")

local PACKAGES_INDEX_PATH = path.join(project.PACKAGES_PATH, "_Index")

local function move(src: path.Pathlike, dest: path.Pathlike)
	local res = process.run({ "mv", tostring(src), tostring(dest) }, {
		stdio = "inherit",
	})
	assert(res.ok, res.stderr)
end

--[[
	Installs the dependencies in `pkg.luau`. `--vendor` copies each one into a
	`.lpm/<key>@<rev>` folder, and the `lpm` alias in `.config.luau` points at
	`.lpm`. When a vendored package requires through `@lpm`, the require uses
	the `lpm` alias of whichever project vendored it. So any project that
	vendors such a package has to define the same alias.
	The following issue tracks removing that requirement:
	https://github.com/flipbook-labs/flipbook/issues/694

	The rest of this script requires flipbook-batteries from `.lpm`, so this
	runs first.
]]
do
	local res = process.run({
		"lute",
		"pkg",
		"install",
		"--vendor",
	}, {
		stdio = "inherit",
	})
	assert(res.ok, "lute pkg install failed")
end

do
	local CodeQuality = require("@lpm/code-quality@v0.11.0")
	local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.14.0")

	local run = FlipbookBatteries.run
	local find = FlipbookBatteries.find

	--[[
		Some of our Wally packages are written with string requires, which
		ModuleLoader and Jest can't load yet (flipbook-labs/module-loader#70).
		CodeQuality's `convertRequire` code mod rewrites them in place into
		instance requires. It looks each module up in the sourcemap that
		`installWallyPackages` writes, which covers `Packages/_Index`.
	]]
	local function patchStringRequires()
		local packages = {
			"^luaulog$",
			"^charm$",
			"^react%-charm$",
		}

		local sourceFolders: { string } = {}
		for _, package in packages do
			local packageRoot = find(tostring(PACKAGES_INDEX_PATH), package)[1]
			assert(packageRoot, `no package found matching "{package}"`)
			print(`patching {packageRoot}`)
			table.insert(sourceFolders, path.format(path.join(packageRoot, "src")))
		end

		CodeQuality.transform(CodeQuality.Mod.ConvertRequire, sourceFolders, {
			sourcemap = "sourcemap.json",
		})
	end

	local function linkCompanionPackage()
		-- Expose the local `workspace/flipbook-api` package as `@pkg/Flipbook`
		-- so stories and code samples import it the same way external projects
		-- do. `wally-package-types` below fills in its exported types.
		local linkerPath = path.join(project.PACKAGES_PATH, "Flipbook.lua")
		fs.writeStringToFile(linkerPath, 'return require(script.Parent.Parent.workspace["flipbook-api"])\n')
	end

	local function installWallyPackages()
		run("wally", { "install" })
		linkCompanionPackage()
		run("rojo", {
			"sourcemap",
			project.SOURCEMAP_PROJECT_PATH,
			"-o",
			"sourcemap.json",
		})
		run("wally-package-types", { "--sourcemap", "sourcemap.json", project.PACKAGES_PATH })

		patchStringRequires()
	end

	--[[
		Flipbook gets React from Wally, and Roblox's packages bring a copy of
		their own. Two copies of React can't share components, so every Roblox
		package has to use Flipbook's. This returns the `--external` value
		that tells roblox-packages to point a package's linkers at the Wally
		copy and to leave Roblox's copy out. The value is double-quoted
		for the shell, with single quotes inside it, because that reads the
		same on Windows as everywhere else.
	]]
	local function getExternal(name: string): string
		local robloxPackages = path.basename(project.ROBLOX_PACKAGES_PATH)
		local packages = path.basename(project.PACKAGES_PATH)
		return `"{name}=script:FindFirstAncestor('{robloxPackages}').Parent.{packages}.{name}"`
	end

	local function installRobloxPackages()
		local tmpdir = system.tmpdir()

		run("roblox-packages", {
			"install",
			tmpdir,
			"--version",
			project.ROBLOX_PACKAGES_VERSION,
			"-d",
			"Foundation",
			"--external",
			getExternal("React"),
			"--external",
			getExternal("ReactRoblox"),
		})

		local dest = project.ROBLOX_PACKAGES_PATH
		if fs.exists(dest) and fs.type(dest) == "dir" then
			fs.removeDirectory(dest, {
				recursive = true,
			})
		end
		move(path.join(tmpdir, "Packages"), project.ROBLOX_PACKAGES_PATH)
	end

	--[[
		Foundation's StyleSheetRegistry and Translator modules create instances
		as soon as they're required. They parent them to whatever Foundation's
		getMainGui helper returns: CoreGui when the code can read it, or the
		player's PlayerGui in a running game. Tests run headless in the cloud
		through rocale, where neither is available, so getMainGui returns nil.
		Each module then asserts the result isn't nil, which fails because the
		test runner sets `_G.__DEV__`. Translator would error on the nil parent
		even without the assert.

		This patch removes the assert from both modules and falls back to
		Foundation's own folder in `_Index` as the parent. When getMainGui finds
		a GUI, the fallback goes unused. Foundation versions without these
		asserts have nothing to match, and the patch leaves them as they are.
	]]
	local function patchFoundationMainGui()
		local foundationRoot = path.join(project.ROBLOX_PACKAGES_PATH, "_Index", "Foundation")
		assert(fs.exists(foundationRoot), "no Foundation package found in RobloxPackages")

		for _, descendant in getDescendants(foundationRoot) do
			local extension = path.extname(descendant)
			if fs.type(descendant) ~= "file" or (extension ~= ".lua" and extension ~= ".luau") then
				continue
			end

			local source = fs.readFileToString(descendant)
			local patched, count = source:gsub(
				'local mainGui = getMainGui%(%)\ndevAssert%(mainGui ~= nil, "MainGui not found"%)\n',
				"local mainGui = getMainGui() or FoundationRoot\n"
			)
			if count > 0 then
				print(`patching {descendant}`)
				fs.writeStringToFile(descendant, patched)
			end
		end
	end

	-- The vault's code-sample plugin is only for people who read the docs in
	-- Obsidian, and building it needs Node's `npx`. Without Node, this skips the
	-- plugin so the rest of the install still runs.
	local function installObsidianPlugin()
		local hasNpx = process.run({ "sh", "-c", "command -v npx" }).ok
		if not hasNpx then
			print("Skipping the Obsidian code-sample plugin because npx isn't installed")
			return
		end

		local pluginSrc = path.join(project.REPO_PATH, "docs", "code-samples", "obsidian")
		local outDir = path.join(project.REPO_PATH, "docs", "obsidian-vault", ".obsidian", "plugins", "code-sample")

		run("mkdir", { "-p", outDir })

		run("npx", {
			"--yes",
			"esbuild@0.21.5",
			path.join(pluginSrc, "main.ts"),
			"--bundle",
			"--format=cjs",
			"--platform=node",
			"--target=es2020",
			"--external:obsidian",
			`--outfile={path.join(outDir, "main.js")}`,
		})

		run("cp", {
			path.join(pluginSrc, "manifest.json"),
			path.join(pluginSrc, "styles.css"),
			outDir,
		})
	end

	local function pruneDevelopmentFiles()
		-- Prune any third-party tests or stories that may have slipped through
		local prunedFiles = {
			"*.spec.lua*",
			"*.story.lua*",
			"*.storybook.lua*",
		}
		for _, packagesPath in { project.PACKAGES_PATH, project.ROBLOX_PACKAGES_PATH } do
			for _, pattern in prunedFiles do
				run("find", {
					packagesPath,
					"-type",
					"f",
					"-name",
					`"{pattern}"`,
					"-delete",
				})
			end
		end
	end

	local function createEnvFile()
		local envPath = path.join(project.REPO_PATH, ".env")
		if fs.exists(envPath) then
			return
		end
		local template = fs.readFileToString(path.join(project.REPO_PATH, ".env.template"))
		fs.writeStringToFile(envPath, template)
		print("Created .env from .env.template")
	end

	run("lute", { "setup" })

	createEnvFile()
	installObsidianPlugin()
	installRobloxPackages()
	patchFoundationMainGui()
	installWallyPackages()
	pruneDevelopmentFiles()
end

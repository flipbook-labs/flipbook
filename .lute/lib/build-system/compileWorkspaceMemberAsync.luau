local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.13.1")
local fs = require("@std/fs")
local path = require("@std/path")

local project = require("@repo/project")
local runBuildGroupAsync = require("@scripts/lib/build-system/runBuildGroupAsync")
local runCodeModsAsync = require("@scripts/lib/build-system/runCodeModsAsync")
local types = require("@scripts/lib/build-system/types")

local copyInto = FlipbookBatteries.copyInto
local run = FlipbookBatteries.run

type BuildContext = types.BuildContext

local function compileWorkspaceMemberAsync(memberPath: path.Pathlike, context: BuildContext): path.Path
	local relativeMemberPath = path.relative(project.REPO_PATH, memberPath)
	local memberBuildPath = path.join(memberPath, "build")

	runBuildGroupAsync({
		name = `📦 build {relativeMemberPath}`,
		paths = {
			memberPath,
		},
		context = context,
		step = function()
			fs.removeDirectory(memberBuildPath, {
				recursive = true,
			})

			local memberSourcePath = path.join(memberPath, "src")
			copyInto(memberSourcePath, memberBuildPath)

			runCodeModsAsync({
				sourceFolder = memberSourcePath,
				buildFolder = memberBuildPath,
				paths = { memberBuildPath },
				context = context,
			})
		end,
	})

	--[[
		Every channel compiles this member into the same build folder, so a dev
		or beta build leaves spec and story files there for prod to remove.
		runBuildGroupAsync skips a step when its paths hash the same as on the
		previous prod build. The folder can hash the same while still holding
		those files, so the removal runs on every prod build instead.
	]]
	if context.channel == types.Channel.Prod then
		for _, pattern in project.PROD_CONFIG.prunedFiles do
			run("find", {
				memberBuildPath,
				"-type",
				"f",
				"-name",
				`"{pattern}"`,
				"-delete",
			})
		end
	end

	local dest = path.join(context.dest, relativeMemberPath)

	fs.removeDirectory(dest, {
		recursive = true,
	})
	copyInto(memberBuildPath, dest)

	return memberBuildPath
end

return compileWorkspaceMemberAsync

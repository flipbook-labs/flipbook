local fs = require("@std/fs")
local path = require("@std/path")
local process = require("@std/process")
local system = require("@std/system")

local findStudioExecutable = require("@scripts/lib/studio/findStudioExecutable")

export type RunStudioScriptOptions = {
	--- The place Studio opens before the script runs.
	place: path.Pathlike,
	--- A Luau file that Studio runs once the place loads.
	script: path.Pathlike,
	--- Seconds to wait before Studio is killed, from launch to exit.
	timeout: number,
}

export type RunStudioScriptResult = {
	--- What Studio's Output window showed during the run.
	output: string,
	isTimedOut: boolean,
}

--[[
	Opens a place in a new Roblox Studio, runs a Luau script in it, and quits.
	This uses Studio's `--task RunScript` command-line mode, which Roblox
	documents at https://create.roblox.com/docs/studio/cli. The script runs in
	the Edit data model with the same permissions as Studio's command bar, after
	the place has loaded. Installed plugins had loaded by then too when this was
	tried, but the docs don't promise it.

	This waits for Studio to exit. If it runs longer than `timeout`, Lute kills
	Studio's process group, so a run stuck behind a save prompt or a script
	that never returns still ends.

	Studio exits successfully even when the script errors, and the error doesn't
	reach the output. A script that reports results should catch its own errors
	and print them.
]]
local function runStudioScript(options: RunStudioScriptOptions): RunStudioScriptResult
	local outputPath = path.join(system.tmpdir(), `flipbook-studio-output-{process.pid()}.log`)
	if fs.exists(outputPath) then
		fs.remove(outputPath)
	end

	local args = {
		findStudioExecutable(),
		"--task",
		"RunScript",
		"--localPlaceFile",
		tostring(path.resolve(options.place)),
		"--runScriptFile",
		tostring(path.resolve(options.script)),
		"--outputFile",
		tostring(outputPath),
		"--quitAfterExecution",
	}
	-- Keeps Studio from taking focus while it runs. Studio only supports this
	-- argument on macOS.
	if system.os == "Darwin" then
		table.insert(args, "--background")
	end

	local result = process.run(args, {
		timeout = options.timeout,
	})

	local output = if fs.exists(outputPath) then fs.readFileToString(outputPath) else ""
	if fs.exists(outputPath) then
		fs.remove(outputPath)
	end

	return {
		output = output,
		isTimedOut = result.timedOut == true,
	}
end

return runStudioScript

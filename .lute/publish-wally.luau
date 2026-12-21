--[[
	Publishes the Flipbook companion package (`workspace/flipbook-api`) to Wally.

	Usage:
	  lute run publish-wally

	Build first with `lute run build package --channel prod`. When
	WALLY_REGISTRY_TOKEN is set, in the environment or in `.env`, this signs in
	with that token first, replacing any saved token. Otherwise it uses the
	saved one.
]]
local FlipbookBatteries = require("@lpm/flipbook-batteries@v0.13.1")
local path = require("@std/path")
local process = require("@std/process")

local project = require("@repo/project")

local run = FlipbookBatteries.run

FlipbookBatteries.dotenv()

local packageDir = path.join(project.WORKSPACE_PATH, "flipbook-api")

local token = process.env.WALLY_REGISTRY_TOKEN
if token ~= nil and token ~= "" then
	-- `run` prints each command it runs, which would put the token in the log.
	local login = process.run({
		"wally",
		"login",
		"--token",
		token,
	})
	assert(login.ok, `wally login failed: {login.stderr}`)
end

run("wally", { "publish" }, {
	cwd = packageDir,
})

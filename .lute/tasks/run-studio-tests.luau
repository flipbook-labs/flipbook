--[[
	Runs in Roblox Studio through `--task RunScript`, started by
	`lute run test --studio`. It asks Flipbook's dev plugin to run the
	`.studio.spec` modules and prints the result as one JSON line for the
	script that started Studio to read.

	When `--filter` is passed, the place that `lute run test --studio` builds
	for the run carries it as a `TestPathPattern` attribute on Workspace.

	Studio exits successfully even when a script errors, and the error doesn't
	appear in the output. So every failure, including a missing gateway, is
	caught here and printed in the same JSON line.
]]

local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

-- `lute run test` looks for the line that starts with this.
local RESULT_PREFIX = "FLIPBOOK_STUDIO_TESTS_RESULT "

-- Installed plugins usually load before the script runs, but nothing
-- guarantees it, so the script waits for the dev plugin's gateway.
local GATEWAY_TIMEOUT_SECONDS = 60

local ok, response = pcall(function()
	local gateway = CoreGui:WaitForChild("FlipbookTestGateway", GATEWAY_TIMEOUT_SECONDS)
	if not gateway or not gateway:IsA("BindableFunction") then
		error("FlipbookTestGateway didn't appear. Is Flipbook's dev plugin installed?")
	end

	return gateway:Invoke({
		method = "call",
		action = "runTests",
		params = {
			testPathPattern = workspace:GetAttribute("TestPathPattern"),
		},
	})
end)

-- A failure here takes the same shape as a gateway error response, so the
-- script that started Studio reads both the same way.
local payload = if ok
	then response
	else {
		ok = false,
		-- lute-lint-ignore(no_error_field)
		error = tostring(response),
	}

print(RESULT_PREFIX .. HttpService:JSONEncode(payload))

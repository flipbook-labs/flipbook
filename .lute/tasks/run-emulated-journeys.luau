--[[
	`r-interface record --harness` requires this module and calls the returned
	function inside the snapshot place built by `.lute/test.luau`. That place
	mounts the dev build at `ReplicatedStorage.Flipbook`, which does not exist
	at this file's source path during static analysis, so `require` is cast.
]]
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	local TestRunner = (require :: unknown)(ReplicatedStorage.Flipbook.workspace["test-runner"])

	TestRunner.runJourneys()
end

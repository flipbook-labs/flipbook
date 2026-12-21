local ReplicatedStorage = game:GetService("ReplicatedStorage")

local serializeJourney = require("@root/Engine/serializeJourney")
local types = require("@root/types")

type Journey = types.Journey

local EXPORT_FOLDER_NAME = "PlaybackRecorderJourneys"

local function openJourneyScript(plugin: Plugin, journey: Journey): ModuleScript
	local folder = ReplicatedStorage:FindFirstChild(EXPORT_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = EXPORT_FOLDER_NAME
		folder.Parent = ReplicatedStorage
	end

	local scriptName = `{journey.id}.journey`
	local existing = folder:FindFirstChild(scriptName)
	local moduleScript: ModuleScript
	if existing and existing:IsA("ModuleScript") then
		moduleScript = existing
	else
		moduleScript = Instance.new("ModuleScript")
		moduleScript.Name = scriptName
		moduleScript.Parent = folder
	end

	moduleScript.Source = serializeJourney(journey)
	plugin:OpenScript(moduleScript)
	return moduleScript
end

return openJourneyScript

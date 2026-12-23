local FlipbookStorage = require("@workspace/flipbook-storage/src")

local logger = require("@root/logger")

local tryGetService = FlipbookStorage.tryGetService

local function openScriptDocument(scriptToOpen: LuaSourceContainer)
	local scriptEditorService = tryGetService("ScriptEditorService")
	if scriptEditorService and scriptEditorService:IsA("ScriptEditorService") then
		task.spawn(function()
			local ok, didOpen, problem =
				pcall(scriptEditorService.OpenScriptDocumentAsync, scriptEditorService, scriptToOpen)
			if not ok then
				logger:Warn(`Failed to open {scriptToOpen:GetFullName()}: {didOpen}`)
			elseif not didOpen then
				logger:Warn(`Failed to open {scriptToOpen:GetFullName()}: {problem}`)
			end
		end)
	end
end

return openScriptDocument

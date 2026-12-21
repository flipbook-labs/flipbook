local HttpService = game:GetService("HttpService")

local StepKind = require("@root/Enums/StepKind")
local findMatchingElements = require("@root/Engine/findMatchingElements")
local types = require("@root/types")

type JourneyStep = types.JourneyStep
type TargetSelector = types.TargetSelector

local function findTestId(instance: Instance): string?
	local current: Instance? = instance
	local depth = 0
	while current and current:IsA("GuiObject") and depth < 4 do
		for _, tag in current:GetTags() do
			local testId = tag:match("^data%-testid=(.+)$")
			if testId then
				return testId
			end
		end
		current = current.Parent
		depth += 1
	end
	return nil
end

local function findVisibleText(guiObject: GuiObject): string?
	if (guiObject:IsA("TextButton") or guiObject:IsA("TextLabel")) and guiObject.Text ~= "" then
		return guiObject.Text
	end
	for _, descendant in guiObject:GetDescendants() do
		if (descendant:IsA("TextLabel") or descendant:IsA("TextButton")) and descendant.Text ~= "" then
			return descendant.Text
		end
	end
	return nil
end

local function findVisibleImage(guiObject: GuiObject): string?
	if (guiObject:IsA("ImageButton") or guiObject:IsA("ImageLabel")) and guiObject.Image ~= "" then
		return guiObject.Image
	end
	for _, descendant in guiObject:GetDescendants() do
		if (descendant:IsA("ImageLabel") or descendant:IsA("ImageButton")) and descendant.Image ~= "" then
			return descendant.Image
		end
	end
	return nil
end

--[[
	Builds a visible-first selector for a clicked GuiObject inside `stage`:
	visible text -> visible image -> `data-testid` escape hatch -> stage-relative
	coordinates fallback. Checks uniqueness immediately so ambiguous captures are
	flagged in the inspector.
]]
local function buildClickSelector(stage: Frame, guiObject: GuiObject): (TargetSelector, string)
	local relPos = guiObject.AbsolutePosition - stage.AbsolutePosition + guiObject.AbsoluteSize / 2
	local fallbackPos = {
		x = math.floor(relPos.X + 0.5),
		y = math.floor(relPos.Y + 0.5),
	}

	local text = findVisibleText(guiObject)
	if text then
		local selector: TargetSelector = {
			text = text,
			fallbackPos = fallbackPos,
		}
		local matches = findMatchingElements(stage, selector)
		if #matches > 1 then
			local testId = findTestId(guiObject)
			if testId then
				return {
					testId = testId,
					fallbackPos = fallbackPos,
				}, `Click [{testId}]`
			end
			selector.isAmbiguous = true
		end
		return selector, `Click "{text}"`
	end

	local image = findVisibleImage(guiObject)
	if image then
		local selector: TargetSelector = {
			image = image,
			fallbackPos = fallbackPos,
		}
		local matches = findMatchingElements(stage, selector)
		if #matches > 1 then
			local testId = findTestId(guiObject)
			if testId then
				return {
					testId = testId,
					fallbackPos = fallbackPos,
				}, `Click [{testId}]`
			end
			selector.isAmbiguous = true
		end
		return selector, "Click icon"
	end

	local testId = findTestId(guiObject)
	if testId then
		return {
			testId = testId,
			fallbackPos = fallbackPos,
		}, `Click [{testId}]`
	end

	return {
		fallbackPos = fallbackPos,
	}, `Click ({fallbackPos.x}, {fallbackPos.y})`
end

--[[
	Listens to GuiObject descendants inside `stage` to record clicks and TextBox
	edits. UserInputService.InputBegan does not fire inside a DockWidgetPluginGui,
	so recording attaches directly to descendant GuiObjects instead.
]]
local function attachStageRecorder(stage: Frame, onStepRecorded: (step: JourneyStep) -> ()): () -> ()
	local startTime = os.clock()
	local lastClickTime = -1
	local stageConnections: { RBXScriptConnection } = {}
	local instanceConnections: { [Instance]: { RBXScriptConnection } } = {}

	local function getRoundedTimestamp(): number
		return math.floor((os.clock() - startTime) * 10 + 0.5) / 10
	end

	local function hookInstance(instance: Instance)
		if instanceConnections[instance] or not instance:IsA("GuiObject") then
			return
		end

		local list: { RBXScriptConnection } = {}
		instanceConnections[instance] = list

		if instance:IsA("TextBox") then
			table.insert(
				list,
				instance.FocusLost:Connect(function()
					if instance.Text == "" then
						return
					end
					local placeholder = if instance.PlaceholderText ~= "" then instance.PlaceholderText else nil
					local selector: TargetSelector = if placeholder
						then {
							placeholder = placeholder,
						}
						else {
							testId = findTestId(instance),
						}

					onStepRecorded({
						id = `rec-{HttpService:GenerateGUID(false):sub(1, 6)}`,
						time = getRoundedTimestamp(),
						kind = StepKind.Type,
						label = `Type "{instance.Text}"`,
						target = selector,
						value = instance.Text,
					})
				end)
			)
		else
			table.insert(
				list,
				instance.InputBegan:Connect(function(input)
					if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
						return
					end

					-- Nested GuiObjects can fire on the same click frame.
					local now = os.clock()
					if now - lastClickTime < 0.08 then
						return
					end
					lastClickTime = now

					local selector, label = buildClickSelector(stage, instance)
					onStepRecorded({
						id = `rec-{HttpService:GenerateGUID(false):sub(1, 6)}`,
						time = getRoundedTimestamp(),
						kind = StepKind.Click,
						label = label,
						target = selector,
					})
				end)
			)
		end
	end

	for _, descendant in stage:GetDescendants() do
		hookInstance(descendant)
	end

	table.insert(
		stageConnections,
		stage.DescendantAdded:Connect(function(descendant)
			hookInstance(descendant)
		end)
	)

	table.insert(
		stageConnections,
		stage.DescendantRemoving:Connect(function(descendant)
			local list = instanceConnections[descendant]
			if list then
				for _, connection in list do
					connection:Disconnect()
				end
				instanceConnections[descendant] = nil
			end
		end)
	)

	return function()
		for _, connection in stageConnections do
			connection:Disconnect()
		end
		for _, list in instanceConnections do
			for _, connection in list do
				connection:Disconnect()
			end
		end
		table.clear(instanceConnections)
	end
end

return attachStageRecorder

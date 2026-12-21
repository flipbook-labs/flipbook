local UserInputService = game:GetService("UserInputService")

local StepKind = require("@root/Enums/StepKind")
local findMatchingElements = require("@root/Engine/findMatchingElements")
local inputTiming = require("@root/Engine/inputTiming")
local scrollIntoView = require("@root/Engine/scrollIntoView")
local types = require("@root/types")

type CustomActionDefinition = types.CustomActionDefinition
type InputTiming = inputTiming.InputTiming
type JourneyStep = types.JourneyStep
type StepExecutionResult = types.StepExecutionResult
type TargetSelector = types.TargetSelector

local WAIT_TIMEOUT = 10
local LAYOUT_TIMEOUT = 2
local SETTLE_SECONDS = 0.35
local SETTLE_TIMEOUT = 4

local function describeStageLayout(stage: Frame): string
	local parts: { string } = {}
	for _, descendant in stage:GetDescendants() do
		if descendant:IsA("GuiObject") then
			table.insert(parts, `{descendant.AbsolutePosition}{descendant.AbsoluteSize}`)
		end
	end
	return table.concat(parts, ";")
end

local function waitForStageSettled(stage: Frame)
	local settledFor = 0
	local elapsed = 0
	local lastLayout = describeStageLayout(stage)
	while settledFor < SETTLE_SECONDS and elapsed < SETTLE_TIMEOUT do
		local frameTime = task.wait()
		elapsed += frameTime
		local layout = describeStageLayout(stage)
		settledFor = if layout == lastLayout then settledFor + frameTime else 0
		lastLayout = layout
	end
end

local function summarizeVisibleText(stage: Frame): string
	local seen: { [string]: boolean } = {}
	local texts: { string } = {}
	for _, descendant in stage:GetDescendants() do
		if
			(descendant:IsA("TextLabel") or descendant:IsA("TextButton"))
			and descendant.Visible
			and descendant.Text ~= ""
		then
			if not seen[descendant.Text] then
				seen[descendant.Text] = true
				table.insert(texts, `"{descendant.Text}"`)
				if #texts >= 14 then
					break
				end
			end
		end
	end
	return table.concat(texts, ", ")
end

local function waitForStableBounds(target: GuiObject)
	local elapsed = 0
	local lastPosition = target.AbsolutePosition
	local lastSize = target.AbsoluteSize

	while true do
		elapsed += task.wait()
		local isSized = target.AbsoluteSize.X > 0 and target.AbsoluteSize.Y > 0
		local isStill = target.AbsolutePosition == lastPosition and target.AbsoluteSize == lastSize
		if isSized and isStill then
			return
		end
		if elapsed > LAYOUT_TIMEOUT then
			return
		end
		lastPosition = target.AbsolutePosition
		lastSize = target.AbsoluteSize
	end
end

local function waitForUniqueMatch(stage: Frame, selector: TargetSelector, timeout: number): (GuiObject?, string?)
	local elapsed = 0
	local lastMatchCount = 0

	while elapsed <= timeout do
		local matches = findMatchingElements(stage, selector)
		lastMatchCount = #matches
		if lastMatchCount == 1 then
			return matches[1], nil
		end
		elapsed += task.wait(0.05)
	end

	if lastMatchCount > 1 then
		return nil, `Selector matched {lastMatchCount} elements; narrow it or add a testId`
	end
	return nil, nil
end

local function sendClickAt(widget: DockWidgetPluginGui, position: Vector2, timing: InputTiming)
	local virtualInput = UserInputService:CreateVirtualInput(widget)
	virtualInput:SendMousePosition(position)
	task.wait(timing.move)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, true)
	task.wait(timing.press)
	virtualInput:SendMouseButton(position, Enum.UserInputType.MouseButton1, false)
	task.wait(timing.release)
end

local function sendKey(virtualInput: VirtualInput, keyCode: Enum.KeyCode, timing: InputTiming)
	virtualInput:SendKey(true, keyCode, false)
	task.wait(timing.key)
	virtualInput:SendKey(false, keyCode, false)
	task.wait(timing.key)
end

export type ExecuteStepOptions = {
	widget: DockWidgetPluginGui,
	stage: Frame,
	actionsByName: { [string]: CustomActionDefinition },
	step: JourneyStep,
	speedMultiplier: number,
	isFastForward: boolean,
	onCursorMove: ((stageRelativePos: Vector2) -> ())?,
}

local function executeStepAsync(options: ExecuteStepOptions): StepExecutionResult
	local timing = inputTiming.getInputTiming(options.speedMultiplier, options.isFastForward)

	if options.step.kind == StepKind.Action then
		if not options.step.actionName or options.step.actionName == "" then
			return {
				isSuccess = false,
				problem = "Action step is missing an actionName",
			}
		end

		local action = options.actionsByName[options.step.actionName]
		if not action then
			return {
				isSuccess = false,
				problem = `Action "{options.step.actionName}" is not registered on the current target`,
			}
		end

		local ok, problem: unknown = pcall(function()
			action.run(options.step.actionArgs or {})
		end)
		if not ok then
			return {
				isSuccess = false,
				problem = `Action "{options.step.actionName}" failed: {problem}`,
			}
		end

		task.wait(timing.release)
		return {
			isSuccess = true,
		}
	end

	if not options.step.target then
		return {
			isSuccess = false,
			problem = `Step "{options.step.label}" has no selector`,
		}
	end

	if options.step.kind == StepKind.Click then
		local target, matchProblem = waitForUniqueMatch(options.stage, options.step.target, WAIT_TIMEOUT)
		if matchProblem then
			return {
				isSuccess = false,
				problem = matchProblem,
			}
		end

		local widgetPos: Vector2
		local stagePos: Vector2
		if target then
			waitForStageSettled(options.stage)
			scrollIntoView(target, options.stage)
			waitForStableBounds(target)
			widgetPos = target.AbsolutePosition - options.widget.AbsolutePosition + target.AbsoluteSize / 2
			stagePos = target.AbsolutePosition - options.stage.AbsolutePosition + target.AbsoluteSize / 2
		elseif options.step.target.fallbackPos then
			stagePos = Vector2.new(options.step.target.fallbackPos.x, options.step.target.fallbackPos.y)
			widgetPos = options.stage.AbsolutePosition - options.widget.AbsolutePosition + stagePos
		else
			return {
				isSuccess = false,
				problem = `Could not find "{options.step.label}" (visible: {summarizeVisibleText(options.stage)})`,
			}
		end

		if options.onCursorMove then
			options.onCursorMove(stagePos)
		end

		sendClickAt(options.widget, widgetPos, timing)
		return {
			isSuccess = true,
			clickPoint = stagePos,
		}
	elseif options.step.kind == StepKind.Type then
		local target, matchProblem = waitForUniqueMatch(options.stage, options.step.target, WAIT_TIMEOUT)
		if matchProblem then
			return {
				isSuccess = false,
				problem = matchProblem,
			}
		end
		if not target or not target:IsA("TextBox") then
			return {
				isSuccess = false,
				problem = `Could not find TextBox for "{options.step.label}"`,
			}
		end

		scrollIntoView(target, options.stage)
		waitForStableBounds(target)
		local widgetPos = target.AbsolutePosition - options.widget.AbsolutePosition + target.AbsoluteSize / 2
		local stagePos = target.AbsolutePosition - options.stage.AbsolutePosition + target.AbsoluteSize / 2
		if options.onCursorMove then
			options.onCursorMove(stagePos)
		end

		sendClickAt(options.widget, widgetPos, timing)
		if not target:IsFocused() then
			return {
				isSuccess = false,
				problem = `Clicking "{options.step.label}" did not focus TextBox`,
			}
		end

		local virtualInput = UserInputService:CreateVirtualInput(options.widget)
		sendKey(virtualInput, Enum.KeyCode.End, timing)
		for _ = 1, utf8.len(target.Text) or #target.Text do
			sendKey(virtualInput, Enum.KeyCode.Backspace, timing)
		end

		if options.step.value and options.step.value ~= "" then
			virtualInput:SendTextInput(options.step.value)
			task.wait(timing.key)
		end

		return {
			isSuccess = true,
			clickPoint = stagePos,
		}
	elseif options.step.kind == StepKind.AssertVisible then
		local target, matchProblem = waitForUniqueMatch(options.stage, options.step.target, WAIT_TIMEOUT)
		if matchProblem then
			return {
				isSuccess = false,
				problem = matchProblem,
			}
		end
		if not target then
			return {
				isSuccess = false,
				problem = `Expected "{options.step.target.text or options.step.target.placeholder or options.step.target.testId or options.step.label}" (visible: {summarizeVisibleText(
					options.stage
				)})`,
			}
		end
		return {
			isSuccess = true,
		}
	elseif options.step.kind == StepKind.AssertGone then
		local elapsed = 0
		while elapsed <= WAIT_TIMEOUT do
			if #findMatchingElements(options.stage, options.step.target) == 0 then
				return {
					isSuccess = true,
				}
			end
			elapsed += task.wait(0.05)
		end
		return {
			isSuccess = false,
			problem = `Expected "{options.step.target.text or options.step.target.placeholder or options.step.target.testId or options.step.label}" to disappear`,
		}
	end

	return {
		isSuccess = false,
		problem = `Unsupported step kind "{options.step.kind}"`,
	}
end

return executeStepAsync

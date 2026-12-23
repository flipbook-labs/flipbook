local RunService = game:GetService("RunService")

local StepStatus = require("@root/runner/StepStatus")
local clickAsync = require("@root/input/clickAsync")
local createRunController = require("@root/runner/createRunController")
local dragAsync = require("@root/input/dragAsync")
local pressKeyAsync = require("@root/input/pressKeyAsync")
local queryShownModule = require("@root/selectors/queryShown")
local scrollIntoView = require("@root/input/scrollIntoView")
local typeAsync = require("@root/input/typeAsync")
local types = require("@root/runner/types")

type JourneyContext = types.JourneyContext
type JourneyContextOptions = types.JourneyContextOptions
type StepRecord = types.StepRecord

local DEFAULT_WAIT_TIMEOUT = 5
local DEFAULT_SETTLE_SECONDS = 0.5
local DEFAULT_SETTLE_TIMEOUT = 15

local CANCELLED_SENTINEL = table.freeze({
	__flipbookJourneyCancelled = true,
})

local function describeLayout(roots: { Instance }): string
	local parts: { string } = {}
	for _, root in roots do
		if root:IsA("GuiObject") then
			table.insert(parts, `{root.AbsolutePosition}{root.AbsoluteSize}`)
		end
		for _, descendant in root:QueryDescendants("GuiObject") do
			local guiObject = descendant :: GuiObject
			table.insert(parts, `{guiObject.AbsolutePosition}{guiObject.AbsoluteSize}`)
		end
	end
	return table.concat(parts, ";")
end

local function cloneSteps(steps: { StepRecord }): { StepRecord }
	local snapshot: { StepRecord } = table.create(#steps)
	for index, step in steps do
		snapshot[index] = table.clone(step)
	end
	return snapshot
end

export type CreatedJourneyContext = {
	context: JourneyContext,
	getSteps: () -> { StepRecord },
	waitRelative: (seconds: number, label: string?) -> (),
	CANCELLED_SENTINEL: typeof(CANCELLED_SENTINEL),
}

local function createJourneyContext(options: JourneyContextOptions): CreatedJourneyContext
	local actions = if options.actions then options.actions else {}
	local controller = if options.controller
		then options.controller
		else createRunController({ fastForward = options.fastForward })
	local settleAfterInput = options.settleAfterInput == true
	local waitTimeout = if options.waitTimeout then options.waitTimeout else DEFAULT_WAIT_TIMEOUT
	local settleSeconds = if options.settleSeconds then options.settleSeconds else DEFAULT_SETTLE_SECONDS
	local settleTimeout = if options.settleTimeout then options.settleTimeout else DEFAULT_SETTLE_TIMEOUT

	local steps: { StepRecord } = {}
	local activeStepIndex = 0

	local function notifySteps()
		if options.onStepsChanged then
			options.onStepsChanged(cloneSteps(steps))
		end
	end

	local function checkCancelled()
		if controller.isCancelled() then
			error(CANCELLED_SENTINEL, 0)
		end
	end

	local function waitHeartbeat(): number
		local dt = 0
		if options.wrapFrame then
			options.wrapFrame(function()
				dt = RunService.Heartbeat:Wait()
			end)
		else
			dt = RunService.Heartbeat:Wait()
		end
		return dt
	end

	local function waitWhilePaused()
		checkCancelled()
		while controller.isPaused() do
			RunService.Heartbeat:Wait()
			checkCancelled()
		end
	end

	local function runFrameWrapped(callback: () -> ())
		if options.wrapFrame then
			options.wrapFrame(callback)
		else
			callback()
		end
	end

	local function settleInternal(after: string)
		local settledFor = 0
		local elapsed = 0
		local lastLayout = describeLayout(options.getRoots())

		while settledFor < settleSeconds do
			waitWhilePaused()
			if elapsed > settleTimeout then
				error(`the UI kept changing for {settleTimeout} seconds after {after}`, 0)
			end
			local frameTime = waitHeartbeat()
			elapsed += frameTime
			local layout = describeLayout(options.getRoots())
			settledFor = if layout == lastLayout then settledFor + frameTime else 0
			lastLayout = layout
		end
	end

	local function waitForSingle(description: string, finder: () -> { GuiObject }): GuiObject
		local elapsed = 0
		while true do
			waitWhilePaused()
			local matches = finder()
			if #matches == 1 then
				return matches[1]
			elseif #matches > 1 then
				error(`{description} matched {#matches} elements:\n{queryShownModule.describeMatches(matches)}`, 0)
			end

			if elapsed > waitTimeout then
				error(
					`{description} didn't appear within {waitTimeout} seconds. On screen:\n{queryShownModule.describeScreen(
						options.getRoots()
					)}`,
					0
				)
			end
			elapsed += waitHeartbeat()
		end
	end

	local function waitForNone(description: string, finder: () -> { GuiObject })
		local elapsed = 0
		while #finder() > 0 do
			waitWhilePaused()
			if elapsed > waitTimeout then
				error(`{description} was still shown after {waitTimeout} seconds`, 0)
			end
			elapsed += waitHeartbeat()
		end
	end

	local function resolveTarget(target: string | GuiObject): GuiObject
		if typeof(target) == "Instance" then
			return target
		end
		return waitForSingle(`selector "{target}"`, function()
			return queryShownModule.queryShown(options.getRoots(), target)
		end)
	end

	local function waitRelativeDuration(seconds: number)
		checkCancelled()
		if seconds <= 0 or controller.isFastForwarding(activeStepIndex) then
			return
		end

		local remaining = seconds
		while remaining > 0 do
			waitWhilePaused()
			local dt = waitHeartbeat()
			checkCancelled()
			if not controller.isPaused() then
				remaining -= dt * controller.getSpeed()
			end
		end
	end

	local function beginStep(kind: string, label: string): (number, StepRecord, number)
		waitWhilePaused()

		local stepIndex = #steps + 1
		activeStepIndex = stepIndex

		local record: StepRecord = {
			index = stepIndex,
			kind = kind,
			label = label,
			status = StepStatus.Running,
			duration = 0,
			problem = nil,
		}
		table.insert(steps, record)
		notifySteps()

		return stepIndex, record, os.clock()
	end

	local function finishStep(stepIndex: number, record: StepRecord, startedAt: number, ok: boolean, err: unknown)
		record.duration = os.clock() - startedAt

		if not ok then
			if err == CANCELLED_SENTINEL :: unknown then
				record.status = StepStatus.Cancelled
				notifySteps()
				error(CANCELLED_SENTINEL, 0)
			end
			record.status = StepStatus.Failed
			record.problem = tostring(err)
			notifySteps()
			error(err, 0)
		end

		if controller.isCancelled() then
			record.status = StepStatus.Cancelled
			notifySteps()
			error(CANCELLED_SENTINEL, 0)
		end

		record.status = StepStatus.Passed
		notifySteps()

		if controller.shouldPauseAfter(stepIndex) then
			controller.clearPauseTarget()
			controller.pause()
		end
	end

	local function runTrackedStep<T>(kind: string, label: string, body: () -> T): T
		local stepIndex, record, startedAt = beginStep(kind, label)
		local ok, valueOrErr = pcall(body)
		finishStep(stepIndex, record, startedAt, ok, valueOrErr)
		return valueOrErr
	end

	local function runTrackedVoidStep(kind: string, label: string, body: () -> ())
		local stepIndex, record, startedAt = beginStep(kind, label)
		local ok, err = pcall(function(): unknown
			body()
			return nil
		end)
		finishStep(stepIndex, record, startedAt, ok, err)
	end

	local function query(selector: string): { GuiObject }
		waitWhilePaused()
		return queryShownModule.queryShown(options.getRoots(), selector)
	end

	local function waitFor(selector: string): GuiObject
		return runTrackedStep("waitFor", `Wait for {selector}`, function()
			return waitForSingle(`selector "{selector}"`, function()
				return queryShownModule.queryShown(options.getRoots(), selector)
			end)
		end)
	end

	local function waitForGone(selector: string)
		runTrackedVoidStep("waitForGone", `Wait for {selector} gone`, function()
			waitForNone(`selector "{selector}"`, function()
				return queryShownModule.queryShown(options.getRoots(), selector)
			end)
		end)
	end

	local function click(target: string | GuiObject)
		local label = if typeof(target) == "string" then `Click {target}` else `Click {target.Name}`
		runTrackedVoidStep("click", label, function()
			local guiTarget = resolveTarget(target)
			runFrameWrapped(function()
				scrollIntoView(guiTarget, controller.isCancelled)
				clickAsync(options.widget, guiTarget, {
					speed = controller.getSpeed(),
					isFastForward = controller.isFastForwarding(activeStepIndex),
					isCancelled = controller.isCancelled,
				})
			end)
			checkCancelled()
			if settleAfterInput then
				settleInternal(`clicking {label}`)
			end
		end)
	end

	local function drag(target: string | GuiObject, delta: Vector2, duration: number?)
		local label = if typeof(target) == "string" then `Drag {target}` else `Drag {target.Name}`
		runTrackedVoidStep("drag", label, function()
			local guiTarget = resolveTarget(target)
			runFrameWrapped(function()
				dragAsync(options.widget, guiTarget, delta, {
					duration = duration,
					speed = controller.getSpeed(),
					isFastForward = controller.isFastForwarding(activeStepIndex),
					isCancelled = controller.isCancelled,
				})
			end)
			checkCancelled()
			if settleAfterInput then
				settleInternal(`dragging {label}`)
			end
		end)
	end

	local function typeTarget(target: string | GuiObject, text: string)
		local targetLabel = if typeof(target) == "string" then target else target.Name
		runTrackedVoidStep("type", `Type "{text}" into {targetLabel}`, function()
			local guiTarget = resolveTarget(target)
			if not guiTarget:IsA("TextBox") then
				error(`target {guiTarget:GetFullName()} is a {guiTarget.ClassName}, expected TextBox`, 0)
			end
			runFrameWrapped(function()
				scrollIntoView(guiTarget, controller.isCancelled)
				typeAsync(options.widget, guiTarget, text, {
					speed = controller.getSpeed(),
					isFastForward = controller.isFastForwarding(activeStepIndex),
					isCancelled = controller.isCancelled,
				})
			end)
			checkCancelled()
			if settleAfterInput then
				settleInternal(`typing "{text}"`)
			end
		end)
	end

	local function press(keyCode: Enum.KeyCode)
		runTrackedVoidStep("press", `Press {keyCode.Name}`, function()
			runFrameWrapped(function()
				pressKeyAsync(options.widget, keyCode, {
					speed = controller.getSpeed(),
					isFastForward = controller.isFastForwarding(activeStepIndex),
					isCancelled = controller.isCancelled,
				})
			end)
			checkCancelled()
		end)
	end

	local function clickText(text: string, className: string?)
		local label = if className then `Click {className} "{text}"` else `Click "{text}"`
		runTrackedVoidStep("clickText", label, function()
			local target = waitForSingle(`text "{text}"`, function()
				return queryShownModule.queryShownByText(options.getRoots(), text, className)
			end)
			runFrameWrapped(function()
				scrollIntoView(target, controller.isCancelled)
				clickAsync(options.widget, target, {
					speed = controller.getSpeed(),
					isFastForward = controller.isFastForwarding(activeStepIndex),
					isCancelled = controller.isCancelled,
				})
			end)
			checkCancelled()
			if settleAfterInput then
				settleInternal(`clicking "{text}"`)
			end
		end)
	end

	local function typeInto(placeholder: string, text: string)
		runTrackedVoidStep("typeInto", `Type "{text}" into "{placeholder}"`, function()
			local target = waitForSingle(`a TextBox with placeholder "{placeholder}"`, function()
				return queryShownModule.queryShownByPlaceholder(options.getRoots(), placeholder)
			end) :: TextBox
			runFrameWrapped(function()
				scrollIntoView(target, controller.isCancelled)
				typeAsync(options.widget, target, text, {
					speed = controller.getSpeed(),
					isFastForward = controller.isFastForwarding(activeStepIndex),
					isCancelled = controller.isCancelled,
				})
			end)
			checkCancelled()
			if settleAfterInput then
				settleInternal(`typing "{text}"`)
			end
		end)
	end

	local function waitForText(text: string, className: string?): GuiObject
		local label = if className then `Wait for {className} "{text}"` else `Wait for "{text}"`
		return runTrackedStep("waitForText", label, function()
			return waitForSingle(`text "{text}"`, function()
				return queryShownModule.queryShownByText(options.getRoots(), text, className)
			end)
		end)
	end

	local function waitForTextGone(text: string, className: string?)
		local label = if className then `Wait for {className} "{text}" gone` else `Wait for "{text}" gone`
		runTrackedVoidStep("waitForTextGone", label, function()
			waitForNone(`text "{text}"`, function()
				return queryShownModule.queryShownByText(options.getRoots(), text, className)
			end)
		end)
	end

	local function hasText(text: string, className: string?): boolean
		waitWhilePaused()
		return #queryShownModule.queryShownByText(options.getRoots(), text, className) > 0
	end

	local function expectVisible(target: string | GuiObject)
		local label = if typeof(target) == "string" then `Expect {target} visible` else `Expect {target.Name} visible`
		runTrackedVoidStep("expectVisible", label, function()
			if typeof(target) == "Instance" then
				if not target:IsDescendantOf(game) or not queryShownModule.isShown(target) then
					error(`{target:GetFullName()} is not shown`, 0)
				end
				return
			end
			waitForSingle(`selector "{target}"`, function()
				return queryShownModule.queryShown(options.getRoots(), target)
			end)
		end)
	end

	local function expectHidden(selector: string)
		runTrackedVoidStep("expectHidden", `Expect {selector} hidden`, function()
			waitForNone(`selector "{selector}"`, function()
				return queryShownModule.queryShown(options.getRoots(), selector)
			end)
		end)
	end

	local function expectText(text: string, className: string?)
		local label = if className then `Expect {className} "{text}"` else `Expect "{text}"`
		runTrackedVoidStep("expectText", label, function()
			waitForSingle(`text "{text}"`, function()
				return queryShownModule.queryShownByText(options.getRoots(), text, className)
			end)
		end)
	end

	local function expectTextGone(text: string, className: string?)
		local label = if className then `Expect {className} "{text}" gone` else `Expect "{text}" gone`
		runTrackedVoidStep("expectTextGone", label, function()
			waitForNone(`text "{text}"`, function()
				return queryShownModule.queryShownByText(options.getRoots(), text, className)
			end)
		end)
	end

	local function wait(seconds: number)
		runTrackedVoidStep("wait", string.format("Wait %.2fs", seconds), function()
			waitRelativeDuration(seconds)
		end)
	end

	local function settle()
		runTrackedVoidStep("settle", "Settle UI", function()
			settleInternal("an outside change")
		end)
	end

	local function setControl(name: string, value: unknown)
		runTrackedVoidStep("setControl", `Set control "{name}" = {value}`, function()
			if options.setControl == nil then
				error(`setControl("{name}") is unavailable because this runner has no Story controls host`, 0)
			end
			options.setControl(name, value)
			waitHeartbeat()
			if settleAfterInput then
				settleInternal(`setting control "{name}"`)
			end
		end)
	end

	-- lute-lint-ignore(no_any)
	local function action(name: string, ...: any): ...any
		local actionFn = actions[name]
		if actionFn == nil then
			error(`Unknown journey action "{name}"`, 0)
		end
		local stepIndex, record, startedAt = beginStep("action", `Action "{name}"`)
		local packed = table.pack(pcall(actionFn, ...))
		local ok = (packed[1] :: unknown) :: boolean
		local err: unknown = packed[2]
		finishStep(stepIndex, record, startedAt, ok, err)
		return table.unpack(packed, 2, packed.n)
	end

	local function step(label: string, callback: () -> ())
		runTrackedVoidStep("step", label, callback)
	end

	local context: JourneyContext = {
		query = query,
		waitFor = waitFor,
		waitForGone = waitForGone,
		click = click,
		drag = drag,
		type = typeTarget,
		press = press,
		clickText = clickText,
		typeInto = typeInto,
		waitForText = waitForText,
		waitForTextGone = waitForTextGone,
		hasText = hasText,
		expectVisible = expectVisible,
		expectHidden = expectHidden,
		expectText = expectText,
		expectTextGone = expectTextGone,
		wait = wait,
		settle = settle,
		setControl = setControl,
		action = action,
		step = step,
	}

	return {
		context = context,
		getSteps = function(): { StepRecord }
			return cloneSteps(steps)
		end,
		waitRelative = function(seconds: number, label: string?)
			if seconds <= 0 then
				return
			end
			runTrackedVoidStep("startTime", label or string.format("Start after %.2fs", seconds), function()
				waitRelativeDuration(seconds)
			end)
		end,
		CANCELLED_SENTINEL = CANCELLED_SENTINEL,
	}
end

return createJourneyContext

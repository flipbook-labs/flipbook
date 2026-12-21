local types = require("@root/types")

type ActionArgs = types.ActionArgs
type Journey = types.Journey
type TargetSelector = types.TargetSelector

local function escapeString(value: string): string
	local escaped = value:gsub("\\", "\\\\")
	escaped = escaped:gsub('"', '\\"')
	escaped = escaped:gsub("\n", "\\n")
	return escaped
end

local function formatLiteral(value: unknown): string
	if type(value) == "string" then
		return `"{escapeString(value)}"`
	end
	return `{value}`
end

local function appendSelectorLines(lines: { string }, selector: TargetSelector)
	table.insert(lines, "\t\t\ttarget = {")
	if selector.placeholder then
		table.insert(lines, `\t\t\t\tplaceholder = "{escapeString(selector.placeholder)}",`)
	end
	if selector.text then
		table.insert(lines, `\t\t\t\ttext = "{escapeString(selector.text)}",`)
	end
	if selector.className then
		table.insert(lines, `\t\t\t\tclassName = "{escapeString(selector.className)}",`)
	end
	if selector.image then
		table.insert(lines, `\t\t\t\timage = "{escapeString(selector.image)}",`)
	end
	if selector.testId then
		table.insert(lines, `\t\t\t\ttestId = "{escapeString(selector.testId)}",`)
	end
	if
		selector.fallbackPos
		and not selector.text
		and not selector.placeholder
		and not selector.image
		and not selector.testId
	then
		table.insert(lines, `\t\t\t\tfallbackPos = \{ x = {selector.fallbackPos.x}, y = {selector.fallbackPos.y} \},`)
	end
	table.insert(lines, "\t\t\t},")
end

local function appendActionArgsLines(lines: { string }, args: ActionArgs)
	local keys: { string } = {}
	for key in args do
		table.insert(keys, key)
	end
	table.sort(keys)

	table.insert(lines, "\t\t\tactionArgs = {")
	for _, key in keys do
		table.insert(lines, `\t\t\t\t{key} = {formatLiteral(args[key])},`)
	end
	table.insert(lines, "\t\t\t},")
end

local function serializeJourney(journey: Journey): string
	local lines: { string } = {
		"return {",
		`\tid = "{escapeString(journey.id)}",`,
		`\tname = "{escapeString(journey.name)}",`,
		`\ttargetId = "{escapeString(journey.targetId)}",`,
	}

	if journey.viewport then
		table.insert(lines, "\tviewport = {")
		table.insert(lines, `\t\twidth = {journey.viewport.width},`)
		table.insert(lines, `\t\theight = {journey.viewport.height},`)
		table.insert(lines, "\t},")
	end

	table.insert(lines, "\tsteps = {")

	local sorted = table.clone(journey.steps)
	table.sort(sorted, function(a, b)
		if a.time == b.time then
			return a.id < b.id
		end
		return a.time < b.time
	end)

	for _, step in sorted do
		table.insert(lines, "\t\t{")
		table.insert(lines, `\t\t\tid = "{escapeString(step.id)}",`)
		table.insert(lines, `\t\t\ttime = {string.format("%.2f", step.time)},`)
		table.insert(lines, `\t\t\tkind = "{step.kind}",`)
		table.insert(lines, `\t\t\tlabel = "{escapeString(step.label)}",`)

		if step.target then
			appendSelectorLines(lines, step.target)
		end
		if step.value ~= nil then
			table.insert(lines, `\t\t\tvalue = "{escapeString(step.value)}",`)
		end
		if step.actionName then
			table.insert(lines, `\t\t\tactionName = "{escapeString(step.actionName)}",`)
		end
		if step.actionArgs then
			appendActionArgsLines(lines, step.actionArgs)
		end

		table.insert(lines, "\t\t},")
	end

	table.insert(lines, "\t},")
	table.insert(lines, "}")
	return table.concat(lines, "\n") .. "\n"
end

return serializeJourney

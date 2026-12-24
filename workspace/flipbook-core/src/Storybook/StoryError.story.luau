local React = require("@pkg/React")

local StoryError = require("@root/Storybook/StoryError")

local function createSampleModule(name: string, source: string): ModuleScript
	local module = Instance.new("ModuleScript")
	module.Name = name
	module.Source = source
	return module
end

return {
	summary = "Component for displaying story load and validation errors with source context",
	stories = {
		ValidationError = {
			name = "Controls Validation Error",
			story = function()
				local sampleModule = createSampleModule(
					"OutOfRangeNumber.story",
					table.concat({
						"return {",
						"\tcontrols = {",
						"\t\tcount = {",
						'\t\t\ttype = "Number",',
						"\t\t\tdefault = -10,",
						"\t\t\trange = NumberRange.new(0, 100),",
						"\t\t},",
						"\t},",
						"\tstory = function()",
						'\t\treturn Instance.new("Frame")',
						"\tend,",
						"}",
					}, "\n")
				)

				return React.createElement(StoryError, {
					storyModule = sampleModule,
					errorMessage = 'Invalid controls schema: control "count" (Number): default value "-10" must be a number within the range [0, 100]',
					onOpenScript = function(lineNumber)
						print("Open script at line", lineNumber)
					end,
				})
			end,
		},

		RuntimeError = {
			name = "Runtime Error With Stack",
			story = function()
				local _, result = xpcall(function()
					error("attempt to index nil with 'Padding'")
				end, debug.traceback)

				return React.createElement(StoryError, {
					storyModule = script,
					errorMessage = result,
					onOpenScript = function(lineNumber)
						print("Open script at line", lineNumber)
					end,
				})
			end,
		},
	},
}

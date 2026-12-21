local function validateNumberControl(defaultValue: number?, range: NumberRange?, step: number?)
	if defaultValue ~= nil and typeof(defaultValue) ~= "number" then
		error(`expected default to be a number, got {typeof(defaultValue)}`)
	end

	if range ~= nil and typeof(range) ~= "NumberRange" then
		error(`expected range to be a NumberRange, got {typeof(range)}`)
	end

	if step ~= nil and typeof(step) ~= "number" then
		error(`expected step to be a number, got {typeof(step)}`)
	end

	if defaultValue ~= nil and range ~= nil then
		if defaultValue < range.Min or defaultValue > range.Max then
			error(`default value "{defaultValue}" must be within range [{range.Min}, {range.Max}]`)
		end
	end
end

return validateNumberControl

local function validateMultiDefault<T>(items: { T }, defaultValues: { T }?)
	if typeof(items) ~= "table" then
		error(`expected items to be a table, got {typeof(items)}`)
	end

	if defaultValues ~= nil then
		if typeof(defaultValues) ~= "table" then
			error(`expected default to be a table, got {typeof(defaultValues)}`)
		end

		for _, value in defaultValues do
			if table.find(items, value) == nil then
				error(`default value "{value}" was not found in items`)
			end
		end
	end
end

return validateMultiDefault

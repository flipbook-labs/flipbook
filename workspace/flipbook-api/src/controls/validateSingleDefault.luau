local function validateSingleDefault<T>(items: { T }, defaultValue: T?)
	if typeof(items) ~= "table" then
		error(`expected items to be a table, got {typeof(items)}`)
	end

	if defaultValue ~= nil and table.find(items, defaultValue) == nil then
		error(`default value "{defaultValue}" was not found in items`)
	end
end

return validateSingleDefault

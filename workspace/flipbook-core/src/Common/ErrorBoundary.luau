local React = require("@pkg/React")

export type Props = {
	fallback: (problem: string, reset: () -> ()) -> React.Node,
	resetKeys: { unknown }?,
	children: React.Node?,
}

type State = {
	problem: string?,
}

local function haveKeysChanged(previousKeys: { unknown }?, keys: { unknown }?): boolean
	local previous: { unknown } = previousKeys or {}
	local current: { unknown } = keys or {}

	for index, key in current do
		if previous[index] ~= key then
			return true
		end
	end

	for index, key in previous do
		if current[index] ~= key then
			return true
		end
	end

	return false
end

local ErrorBoundary = React.Component:extend("ErrorBoundary")

function ErrorBoundary:init()
	self.state = {
		problem = nil,
	} :: State

	self.reset = function()
		self:setState({
			problem = React.None,
		})
	end
end

function ErrorBoundary.getDerivedStateFromError(err: unknown): State
	return {
		problem = tostring(err),
	}
end

function ErrorBoundary:componentDidUpdate(previousProps: Props)
	local props: Props = self.props
	local state: State = self.state
	if state.problem ~= nil and haveKeysChanged(previousProps.resetKeys, props.resetKeys) then
		self.reset()
	end
end

function ErrorBoundary:render(): React.Node
	local props: Props = self.props
	local state: State = self.state
	if state.problem ~= nil then
		return props.fallback(state.problem, self.reset)
	end

	return props.children
end

return ErrorBoundary

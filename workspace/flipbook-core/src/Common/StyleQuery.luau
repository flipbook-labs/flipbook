local React = require("@pkg/React")

local e = React.createElement
local useLayoutEffect = React.useLayoutEffect
local useRef = React.useRef

export type Props = {
	name: string,
	conditions: { [string]: unknown },
}

local function StyleQuery(props: Props)
	local queryRef = useRef<<StyleQuery?>>(nil)

	useLayoutEffect(function()
		local query = queryRef.current
		if query then
			query:SetConditions(props.conditions)
		end
	end, { props.conditions })

	return e("StyleQuery", {
		Name = props.name,
		ref = queryRef,
	})
end

return React.memo(StyleQuery)

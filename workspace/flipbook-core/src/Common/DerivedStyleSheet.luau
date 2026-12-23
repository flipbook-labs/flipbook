local Foundation = require("@rbxpkg/Foundation")
local React = require("@pkg/React")

local e = React.createElement
local useLayoutEffect = React.useLayoutEffect
local useRef = React.useRef
local useState = React.useState
local useStyleSheet = Foundation.Hooks.useStyleSheet

export type RuleDefinition = {
	selector: string,
	priority: number?,
	properties: { [string]: unknown },
}

export type Props = {
	rules: { [string]: RuleDefinition },
}

local function DerivedStyleRule(props: RuleDefinition)
	local ruleRef = useRef<<StyleRule?>>(nil)

	useLayoutEffect(function()
		local rule = ruleRef.current
		if rule then
			rule:SetProperties(props.properties)
		end
	end, { props.properties })

	return e("StyleRule", {
		Selector = props.selector,
		Priority = props.priority or 1,
		ref = ruleRef,
	})
end

local MemoizedStyleRule = React.memo(DerivedStyleRule)

--[[
	Links a component-local StyleSheet derived from Foundation's active sheet.
	Because only one StyleSheet can govern a GuiObject subtree, deriving from
	Foundation's sheet lets local StyleRules layer on top without losing
	Foundation utility tags.
]]
local function DerivedStyleSheet(props: Props)
	local foundationStyleSheet = useStyleSheet()
	local styleSheet, setStyleSheet = useState<<StyleSheet?>>(nil)

	useLayoutEffect(function()
		if styleSheet and foundationStyleSheet then
			styleSheet:SetDerives({ foundationStyleSheet })
		end
	end, { styleSheet, foundationStyleSheet } :: { unknown })

	local ruleElements: { [string]: React.Node } = {}
	for key, rule in props.rules do
		ruleElements[key] = e(MemoizedStyleRule, rule)
	end

	return e(React.Fragment, nil, {
		StyleSheet = e("StyleSheet", {
			ref = setStyleSheet,
		}, ruleElements),
		StyleLink = if styleSheet
			then e("StyleLink", {
				StyleSheet = styleSheet,
			})
			else nil,
	})
end

return React.memo(DerivedStyleSheet)

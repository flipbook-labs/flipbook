local React = require("@pkg/React")

local types = require("@root/Inspector/types")

type GuiBounds = types.GuiBounds

type BoundsState = {
	gui: GuiBase2d,
	bounds: GuiBounds,
}

local useEffect = React.useEffect
local useState = React.useState

local function useGuiBounds(gui: GuiBase2d?): GuiBounds?
	local boundsState, setBoundsState = useState<<BoundsState?>>(nil)

	useEffect(function(): (() -> ())?
		if gui == nil then
			setBoundsState(nil)
			return nil
		end

		local function updateBounds()
			setBoundsState({
				gui = gui,
				bounds = {
					position = gui.AbsolutePosition,
					size = gui.AbsoluteSize,
					rotation = if gui:IsA("GuiObject") then gui.AbsoluteRotation else 0,
				},
			})
		end

		updateBounds()

		local connections: { RBXScriptConnection } = {
			gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateBounds),
			gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateBounds),
		}

		if gui:IsA("GuiObject") then
			table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteRotation"):Connect(updateBounds))
		end

		return function()
			for _, connection in connections do
				connection:Disconnect()
			end
		end
	end, { gui })

	if gui == nil then
		return nil
	end

	if boundsState ~= nil and boundsState.gui == gui then
		return boundsState.bounds
	end

	return {
		position = gui.AbsolutePosition,
		size = gui.AbsoluteSize,
		rotation = if gui:IsA("GuiObject") then gui.AbsoluteRotation else 0,
	}
end

return useGuiBounds

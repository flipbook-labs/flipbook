local Workspace = game:GetService("Workspace")

local React = require("@pkg/React")
local ReactRoblox = require("@pkg/ReactRoblox")

local function SurfaceGuiStory(): React.Node
	local part, setPart = React.useState<<Part?>>(nil)

	React.useEffect(function()
		local target = Instance.new("Part")
		target.Name = "ReactSurfaceGuiPreview"
		target.Anchored = true
		target.Size = Vector3.new(8, 4, 1)
		target.Position = Vector3.new(0, 5, 0)
		target.Parent = Workspace
		setPart(target)

		return function()
			target:Destroy()
		end
	end, {})

	if part == nil then
		return nil
	end

	return ReactRoblox.createPortal({
		SurfaceGui = React.createElement("SurfaceGui", {
			Adornee = part,
			Face = Enum.NormalId.Front,
			SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
			PixelsPerStud = 50,
		}, {
			Label = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				BorderSizePixel = 0,
				Font = Enum.Font.BuilderSansExtraBold,
				Text = "SurfaceGui in React",
				TextColor3 = Color3.fromRGB(50, 50, 50),
				TextSize = 24,
			}),
		}),
	}, part)
end

return {
	story = function()
		return React.createElement(SurfaceGuiStory)
	end,
}

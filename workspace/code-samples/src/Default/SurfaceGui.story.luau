local Workspace = game:GetService("Workspace")

type Props = {
	container: Instance,
}

return {
	story = function(props: Props)
		local part = Instance.new("Part")
		part.Name = "SurfaceGuiPreview"
		part.Anchored = true
		part.Size = Vector3.new(8, 4, 1)
		part.Position = Vector3.new(0, 5, 0)
		part.Parent = Workspace

		local surfaceGui = Instance.new("SurfaceGui")
		surfaceGui.Adornee = part
		surfaceGui.Face = Enum.NormalId.Front
		surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		surfaceGui.PixelsPerStud = 50
		surfaceGui.Parent = props.container

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		label.BorderSizePixel = 0
		label.Font = Enum.Font.BuilderSansExtraBold
		label.Text = "SurfaceGui Example"
		label.TextColor3 = Color3.fromRGB(50, 50, 50)
		label.TextSize = 24
		label.Parent = surfaceGui

		return function()
			surfaceGui:Destroy()
			part:Destroy()
		end
	end,
}

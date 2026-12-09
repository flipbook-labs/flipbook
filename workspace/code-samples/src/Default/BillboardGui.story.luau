local Workspace = game:GetService("Workspace")

return {
	story = function()
		local part = Instance.new("Part")
		part.Name = "BillboardGuiPreview"
		part.Anchored = true
		part.Size = Vector3.new(2, 2, 2)
		part.Position = Vector3.new(0, 5, 0)
		part.Parent = Workspace

		local billboardGui = Instance.new("BillboardGui")
		billboardGui.Adornee = part
		billboardGui.Size = UDim2.fromOffset(200, 50)
		billboardGui.StudsOffset = Vector3.new(0, 2.5, 0)
		billboardGui.AlwaysOnTop = true
		billboardGui.Parent = part

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		label.BorderSizePixel = 0
		label.Font = Enum.Font.BuilderSansExtraBold
		label.Text = "BillboardGui Example"
		label.TextColor3 = Color3.fromRGB(50, 50, 50)
		label.TextSize = 18
		label.Parent = billboardGui

		return function()
			part:Destroy()
		end
	end,
}

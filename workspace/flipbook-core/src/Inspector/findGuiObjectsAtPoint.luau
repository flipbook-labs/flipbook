type HitEntry = {
	gui: GuiObject,
	order: number,
}

type ChildEntry = {
	instance: Instance,
	zIndex: number,
	index: number,
}

local function isPointInRect(point: Vector2, rect: Rect): boolean
	return point.X >= rect.Min.X and point.X <= rect.Max.X and point.Y >= rect.Min.Y and point.Y <= rect.Max.Y
end

local function intersectRect(a: Rect, b: Rect): Rect?
	local minX = math.max(a.Min.X, b.Min.X)
	local minY = math.max(a.Min.Y, b.Min.Y)
	local maxX = math.min(a.Max.X, b.Max.X)
	local maxY = math.min(a.Max.Y, b.Max.Y)

	if maxX <= minX or maxY <= minY then
		return nil
	end

	return Rect.new(minX, minY, maxX, maxY)
end

local function isPointInGuiObject(gui: GuiObject, point: Vector2): boolean
	if gui.AbsoluteSize.X <= 0 or gui.AbsoluteSize.Y <= 0 then
		return false
	end

	if gui.AbsoluteRotation == 0 then
		return point.X >= gui.AbsolutePosition.X
			and point.X <= gui.AbsolutePosition.X + gui.AbsoluteSize.X
			and point.Y >= gui.AbsolutePosition.Y
			and point.Y <= gui.AbsolutePosition.Y + gui.AbsoluteSize.Y
	end

	local halfWidth = gui.AbsoluteSize.X / 2
	local halfHeight = gui.AbsoluteSize.Y / 2
	local centerX = gui.AbsolutePosition.X + halfWidth
	local centerY = gui.AbsolutePosition.Y + halfHeight
	local dx = point.X - centerX
	local dy = point.Y - centerY

	local radians = math.rad(-gui.AbsoluteRotation)
	local cosAngle = math.cos(radians)
	local sinAngle = math.sin(radians)
	local localX = dx * cosAngle - dy * sinAngle
	local localY = dx * sinAngle + dy * cosAngle

	return math.abs(localX) <= halfWidth and math.abs(localY) <= halfHeight
end

local function getOrderedChildren(parent: Instance, sortByZIndex: boolean): { Instance }
	local children = parent:GetChildren()
	if not sortByZIndex or #children <= 1 then
		return children
	end

	local entries: { ChildEntry } = table.create(#children)
	for index, child in children do
		entries[index] = {
			instance = child,
			zIndex = if child:IsA("GuiObject") then child.ZIndex else 0,
			index = index,
		}
	end

	table.sort(entries, function(a: ChildEntry, b: ChildEntry)
		if a.zIndex ~= b.zIndex then
			return a.zIndex < b.zIndex
		end
		return a.index < b.index
	end)

	local ordered: { Instance } = table.create(#entries)
	for index, entry in entries do
		ordered[index] = entry.instance
	end
	return ordered
end

--[[
	Returns every visible, unclipped GuiObject descendant of `root` that
	contains `point`, ordered from topmost rendered element to bottommost.
	`root` itself is excluded so container wrappers around a Story are never
	picked.
]]
local function findGuiObjectsAtPoint(root: Instance, point: Vector2): { GuiObject }
	local layerCollector = if root:IsA("LayerCollector") then root else root:FindFirstAncestorWhichIsA("LayerCollector")
	local isGlobalZIndex = layerCollector ~= nil and layerCollector.ZIndexBehavior == Enum.ZIndexBehavior.Global

	local hits: { HitEntry } = {}
	local order = 0

	local function visitChildren(parent: Instance, clipRect: Rect?)
		local children = getOrderedChildren(parent, not isGlobalZIndex)
		for _, child in children do
			if child:IsA("UIBase") then
				continue
			end

			if child:IsA("LayerCollector") then
				if child.Enabled then
					visitChildren(child, clipRect)
				end
				continue
			end

			if child:IsA("GuiObject") then
				if not child.Visible then
					continue
				end

				local isInsideClip = clipRect == nil or isPointInRect(point, clipRect)
				if isInsideClip and isPointInGuiObject(child, point) then
					order += 1
					table.insert(hits, {
						gui = child,
						order = order,
					})
				end

				local nextClipRect = clipRect
				if child.ClipsDescendants then
					local childRect = Rect.new(child.AbsolutePosition, child.AbsolutePosition + child.AbsoluteSize)
					nextClipRect = if clipRect then intersectRect(clipRect, childRect) else childRect
					if nextClipRect == nil or not isPointInRect(point, nextClipRect) then
						continue
					end
				end

				visitChildren(child, nextClipRect)
			else
				visitChildren(child, clipRect)
			end
		end
	end

	visitChildren(root, nil)

	if isGlobalZIndex then
		table.sort(hits, function(a: HitEntry, b: HitEntry)
			if a.gui.ZIndex ~= b.gui.ZIndex then
				return a.gui.ZIndex > b.gui.ZIndex
			end
			return a.order > b.order
		end)

		local result: { GuiObject } = table.create(#hits)
		for index, entry in hits do
			result[index] = entry.gui
		end
		return result
	end

	local count = #hits
	local result: { GuiObject } = table.create(count)
	for index = 1, count do
		result[index] = hits[count - index + 1].gui
	end
	return result
end

return findGuiObjectsAtPoint

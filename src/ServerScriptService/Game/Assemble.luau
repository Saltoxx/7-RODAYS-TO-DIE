--!strict
-- Models put together from ones the game already has, for things that have no model of their own yet.
-- One with the same name in ServerStorage.Buildings always wins, so importing a real one replaces these.
-- Each stands on its bottom centre and faces -Z, like the pieces in Building.
local ServerStorage = game:GetService("ServerStorage")
local buildings = ServerStorage:WaitForChild("Buildings")

type Bit = { from: string?, size: Vector3, at: CFrame, name: string?, color: Color3?, material: Enum.Material?, shape: Enum.PartType? }

local function make(name: string, bits: { Bit })
	if buildings:FindFirstChild(name) then
		return
	end
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Built", true)
	for i, bit in bits do
		local source = bit.from and buildings:FindFirstChild(bit.from)
		local mesh = source and source:FindFirstChildWhichIsA("BasePart", true)
		local part: BasePart
		if mesh and source then
			part = mesh:Clone()
			local turn = (source :: Model):GetPivot():ToObjectSpace(mesh.CFrame).Rotation
			part:SetAttribute("Turn", turn)
			part.CFrame = bit.at * turn
			if bit.color then
				local skin = part:FindFirstChildOfClass("SurfaceAppearance")
				if skin then
					skin.Color = bit.color
				end
			end
		else
			local block = Instance.new("Part")
			block.Shape = bit.shape or Enum.PartType.Block
			block.Color, block.Material = bit.color or Color3.fromRGB(90, 88, 84), bit.material or Enum.Material.Metal
			block.TopSurface, block.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			block.CFrame = bit.at
			part = block
		end
		part.Name = bit.name or name
		part.Anchored = true
		part.Size = bit.size
		if i == 1 then
			part.PivotOffset = part.CFrame:Inverse()
			model.PrimaryPart = part
		end
		part.Parent = model
	end
	model.Parent = buildings
end

for name, from in { WindowFrame = "PlankBlock", ConcreteWindowFrame = "ConcreteBlock" } do
	make(name, {
		{ from = from, size = Vector3.new(4, 0.9, 4), at = CFrame.new(0, 0.45, 0) },
		{ from = from, size = Vector3.new(4, 0.7, 4), at = CFrame.new(0, 3.65, 0) },
		{ from = from, size = Vector3.new(0.6, 2.4, 4), at = CFrame.new(-1.7, 2.1, 0) },
		{ from = from, size = Vector3.new(0.6, 2.4, 4), at = CFrame.new(1.7, 2.1, 0) },
	})
end
-- the imported leaves were made looking out, this looks in: they change places so that the handles meet
make("Shutters", {
	{ from = if buildings:FindFirstChild("ShutterLeft") then "ShutterRight" else "PlankPanel", name = "Left", size = Vector3.new(2, 4, 0.3), at = CFrame.new(-1, 2, 0) },
	{ from = if buildings:FindFirstChild("ShutterRight") then "ShutterLeft" else "PlankPanel", name = "Right", size = Vector3.new(2, 4, 0.3), at = CFrame.new(1, 2, 0) },
})
make("WallTorch", {
	{ from = "Torch", size = Vector3.new(0.34, 1.75, 0.34), at = CFrame.new(0, 0.95, 0) * CFrame.Angles(-0.32, 0, 0) },
	{ size = Vector3.new(0.3, 0.7, 0.1), at = CFrame.new(0, 0.55, 0.4), color = Color3.fromRGB(58, 56, 54) },
	{ size = Vector3.new(0.12, 0.12, 0.4), at = CFrame.new(0, 0.55, 0.22), color = Color3.fromRGB(58, 56, 54) },
})
local WOOD, IRON, DARK = Color3.fromRGB(122, 88, 56), Color3.fromRGB(116, 118, 120), Color3.fromRGB(52, 52, 54)
local function rod(length: number, thick: number, at: CFrame, color: Color3, wooden: boolean?): Bit -- along Y
	return { size = Vector3.new(length, thick, thick), at = at * CFrame.Angles(0, 0, math.rad(90)), color = color, shape = Enum.PartType.Cylinder, material = if wooden then Enum.Material.Wood else Enum.Material.Metal }
end
-- tools: the middle is where they are gripped, the shaft goes up
make("Shovel", {
	rod(2.7, 0.17, CFrame.new(0, 0.1, 0), WOOD, true),
	{ size = Vector3.new(0.62, 0.16, 0.18), at = CFrame.new(0, -1.3, 0), color = WOOD, material = Enum.Material.Wood },
	rod(0.5, 0.24, CFrame.new(0, 1.45, 0), DARK),
	{ size = Vector3.new(0.78, 0.8, 0.07), at = CFrame.new(0, 1.95, 0.02) * CFrame.Angles(math.rad(-6), 0, 0), color = IRON },
	{ size = Vector3.new(0.55, 0.55, 0.066), at = CFrame.new(0, 2.32, -0.02) * CFrame.Angles(math.rad(-6), 0, 0) * CFrame.Angles(0, 0, math.rad(45)), color = IRON },
})
local pick: { Bit } = {
	rod(2.6, 0.19, CFrame.new(0, 0.1, 0), WOOD, true),
	{ size = Vector3.new(0.3, 0.34, 0.42), at = CFrame.new(0, 1.35, 0), color = DARK },
}
for _, side in { -1, 1 } do
	table.insert(pick, { size = Vector3.new(0.2, 0.24, 0.62), at = CFrame.new(0, 1.33, side * 0.45) * CFrame.Angles(math.rad(side * 10), 0, 0), color = IRON })
	table.insert(pick, { size = Vector3.new(0.14, 0.17, 0.55), at = CFrame.new(0, 1.2, side * 0.95) * CFrame.Angles(math.rad(side * 22), 0, 0), color = IRON })
end
make("Pickaxe", pick)
local auger: { Bit } = {
	{ size = Vector3.new(0.6, 0.5, 0.75), at = CFrame.new(0, -0.25, -0.2), color = Color3.fromRGB(176, 92, 34) },
	{ size = Vector3.new(0.44, 0.26, 0.5), at = CFrame.new(0, 0.1, -0.2), color = DARK },
	{ size = Vector3.new(0.14, 0.14, 0.7), at = CFrame.new(0, 0.12, 0.3), color = DARK },
	{ size = Vector3.new(0.8, 0.13, 0.13), at = CFrame.new(0, 0.1, -0.62), color = DARK },
	rod(1.9, 0.2, CFrame.new(0, -0.25, -1.45) * CFrame.Angles(math.rad(90), 0, 0), IRON),
}
for i = 0, 6 do
	local wide = if i == 6 then 0.34 else 0.56
	table.insert(auger, { size = Vector3.new(0.06, wide, wide), at = CFrame.new(0, -0.25, -0.78 - i * 0.24) * CFrame.Angles(math.rad(14), math.rad(90), 0), color = IRON, shape = Enum.PartType.Cylinder })
end
make("Auger", auger)
-- the held lantern hangs from its handle, the placed one stands on its base
if not buildings:FindFirstChild("PlacedLantern") then
	local lantern = (buildings:WaitForChild("OilLantern") :: Model):Clone()
	lantern.Name = "PlacedLantern"
	local part = lantern:FindFirstChildWhichIsA("BasePart", true) :: BasePart
	part.PivotOffset = CFrame.new(0, -part.Size.Y / 2, 0) * lantern:GetPivot():ToObjectSpace(part.CFrame).Rotation:Inverse()
	lantern.PrimaryPart = part
	lantern.Parent = buildings
end

return nil

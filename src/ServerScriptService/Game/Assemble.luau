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
make("Shutters", {
	{ from = "PlankPanel", name = "Left", size = Vector3.new(2, 4, 0.3), at = CFrame.new(-1, 2, 0) },
	{ from = "PlankPanel", name = "Right", size = Vector3.new(2, 4, 0.3), at = CFrame.new(1, 2, 0) },
})
make("WallTorch", {
	{ from = "Torch", size = Vector3.new(0.34, 1.75, 0.34), at = CFrame.new(0, 0.95, 0) * CFrame.Angles(-0.32, 0, 0) },
	{ size = Vector3.new(0.3, 0.7, 0.1), at = CFrame.new(0, 0.55, 0.4), color = Color3.fromRGB(58, 56, 54) },
	{ size = Vector3.new(0.12, 0.12, 0.4), at = CFrame.new(0, 0.55, 0.22), color = Color3.fromRGB(58, 56, 54) },
})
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

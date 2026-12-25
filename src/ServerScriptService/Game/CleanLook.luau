--!strict
-- Runs once when a server starts: the first knife, machete and bottle have stained or medicine-label pictures, so they are shown plain.
-- Only the running copy changes. Models are known by mesh, so this does nothing once the remade ones are in.
local ServerStorage = game:GetService("ServerStorage")
local M = Enum.Material
local rgb = Color3.fromRGB

local HANDLE, STEEL = rgb(110, 96, 80), rgb(150, 154, 160)
-- trim = { shape, size, middle, material, colour }, laid over the mesh in its own space
type Plain = { material: Enum.Material, color: Color3, trim: { { any } }? }
local PLAIN: { [string]: Plain } = {
	["rbxassetid://105274205845112"] = { -- HuntingKnife
		material = M.Metal,
		color = STEEL,
		trim = { { "Block", Vector3.new(0.125, 0.46, 0.15), Vector3.new(0, -0.23, 0.005), M.WoodPlanks, HANDLE } },
	},
	["rbxassetid://84715964679400"] = { -- Machete
		material = M.Metal,
		color = STEEL,
		trim = { { "Block", Vector3.new(0.125, 0.5, 0.17), Vector3.new(0, -0.7, 0.015), M.WoodPlanks, HANDLE } },
	},
}
local BOTTLE = "rbxassetid://114425037910445"
local BOTTLE_FOOT = Vector3.new(0.07, -0.229, 0.036) -- the middle of the bottle's underside, in its own space

local function plain(part: MeshPart, look: Plain)
	for _, d in part:GetChildren() do
		if d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	part.TextureID, part.Material, part.Color = "", look.material, look.color
	part:SetAttribute("Plain", true)
	for _, t in look.trim or {} do
		local trim = Instance.new("Part")
		trim.Name = "Trim"
		trim:SetAttribute("Trim", true)
		local size: Vector3 = t[2]
		trim.CFrame = part.CFrame * CFrame.new(t[3])
		if t[1] == "Cylinder" then -- a cylinder lies along X
			trim.Shape = Enum.PartType.Cylinder
			trim.Size = Vector3.new(size.Y, size.X, size.Z)
			trim.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		else
			trim.Size = size
		end
		trim.Material, trim.Color = t[4], t[5]
		trim.Anchored, trim.CanCollide, trim.CanTouch, trim.CanQuery, trim.Massless, trim.CastShadow =
			true, false, false, false, true, false
		trim.Parent = part.Parent
	end
end

return function()
	local store = ServerStorage:WaitForChild("Buildings")
	local roll = store:FindFirstChild("BandageRoll") :: Model?
	for _, root in { store, workspace } :: { Instance } do
		for _, part in root:GetDescendants() do
			if not part:IsA("MeshPart") then
				continue
			end
			local look = PLAIN[part.MeshId]
			local holder = part.Parent :: Instance
			if look then
				plain(part, look)
			elseif part.MeshId == BOTTLE and root == workspace and roll and holder:IsA("Model") then
				local fresh = roll:Clone()
				fresh.Name = holder.Name:gsub("PillBottle", "BandageRoll")
				fresh:PivotTo(part.CFrame * CFrame.new(BOTTLE_FOOT))
				fresh.Parent = holder.Parent
				holder:Destroy()
			end
		end
	end
end

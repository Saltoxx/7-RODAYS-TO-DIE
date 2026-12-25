--!strict
-- Draws grass, ferns and weeds around the camera on this player's device only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Planting = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Planting")) :: any
local templates = ReplicatedStorage:WaitForChild("GroundPlants")

local SQUARE = 40 -- a multiple of the ground layer's cell
local player = game:GetService("Players").LocalPlayer
local root = Instance.new("Folder")
root.Name = "GroundCover"
root.Parent = workspace

local plants: { [string]: { part: MeshPart, offset: CFrame } } = {}
for _, model in templates:GetChildren() do
	local part = model:FindFirstChildWhichIsA("MeshPart") :: MeshPart
	plants[model.Name] = { part = part, offset = model:GetPivot():ToObjectSpace(part.CFrame) }
end

-- floors Town.place / Town.placeCity marked across every town: { x0, z0, x1, z1 }
local HttpService = game:GetService("HttpService")
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen")) :: any
type TownBounds = { x0: number, z0: number, x1: number, z1: number, rects: { { number } } }
local townZones: { [string]: TownBounds } = {}

local function registerTown(inst: Instance)
	local raw = inst:GetAttribute("Floors")
	if type(raw) ~= "string" then
		return
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or type(decoded) ~= "table" then
		return
	end
	local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
	for _, f in decoded :: { { number } } do
		x0, z0 = math.min(x0, f[1] - 1), math.min(z0, f[2] - 1)
		x1, z1 = math.max(x1, f[3] + 1), math.max(z1, f[4] + 1)
	end
	townZones[inst.Name] = { x0 = x0, z0 = z0, x1 = x1, z1 = z1, rects = decoded :: { { number } } }
end

for _, t in Gen.TOWNS do
	local folder = workspace:FindFirstChild(t.name)
	if folder then
		registerTown(folder)
	end
end
if not townZones.Harlow then
	registerTown(workspace:WaitForChild("Harlow"))
end
workspace.ChildAdded:Connect(function(child)
	if child:GetAttribute("Floors") then
		registerTown(child)
	else
		child:GetAttributeChangedSignal("Floors"):Connect(function()
			registerTown(child)
		end)
	end
end)

local function indoors(at: Vector3): boolean
	for _, zone in townZones do
		if at.X >= zone.x0 and at.X <= zone.x1 and at.Z >= zone.z0 and at.Z <= zone.z1 then
			for _, f in zone.rects do
				if at.X > f[1] - 1 and at.X < f[3] + 1 and at.Z > f[2] - 1 and at.Z < f[4] + 1 then
					return true
				end
			end
		end
	end
	return false
end

local function grow(x: number, z: number): Folder
	local folder = Instance.new("Folder")
	for _, s in Planting.spots("ground", x, z, SQUARE) do
		if indoors(s.cframe.Position) then
			continue
		end
		local plant = plants[s.name]
		local part = plant.part:Clone()
		part.Size *= s.scale
		part.CFrame = s.cframe * CFrame.new(plant.offset.Position * s.scale) * plant.offset.Rotation
		part.Parent = folder
	end
	folder.Parent = root
	return folder
end

local grown: { [Vector3]: Folder } = {} -- Vector3 keys match by value, Vector2 keys do not
local HALF = Vector3.new(SQUARE / 2, 0, SQUARE / 2)
while true do
	local eye = (workspace.CurrentCamera :: Camera).CFrame.Position * Vector3.new(1, 0, 1)
	local radius = player:GetAttribute("GrassDistance") or 150 -- set on the settings page
	for at, folder in grown do
		if (at + HALF - eye).Magnitude > radius + SQUARE or radius == 0 then
			folder:Destroy()
			grown[at] = nil
		end
	end
	local best: Vector3?, nearest = nil, radius
	local reach = math.ceil(radius / SQUARE)
	local cx, cz = math.floor(eye.X / SQUARE), math.floor(eye.Z / SQUARE)
	for i = cx - reach, cx + reach do
		for k = cz - reach, cz + reach do
			local at = Vector3.new(i, 0, k) * SQUARE
			local d = (at + HALF - eye).Magnitude
			if d < nearest and not grown[at] then
				best, nearest = at, d
			end
		end
	end
	if best then
		grown[best] = grow(best.X, best.Z)
		task.wait() -- one square a frame, nearest first
	else
		task.wait(0.25)
	end
end

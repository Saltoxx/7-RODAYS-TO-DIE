--!strict
-- Daytime Aerial Supply Airdrops: picks a spot and a heading, which every client flies for itself (AirdropFlight, so it is smooth),
-- puts the orange Supply Crate down when it lands, ignites a tall red signal flare on touchdown, and publishes active crate coordinates for the World Map & Compass.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local World = require(script.Parent.World)
local Flight = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("AirdropFlight"))
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))

local Airdrops = {}

local folder = Instance.new("Folder")
folder.Name = "Airdrops"
folder.Parent = workspace

type DropEntry = { id: number, model: Model?, pos: Vector3, landed: boolean, createdAt: number }
local active: { [number]: DropEntry } = {}
local nextId = 0
local nextAutoDrop = os.clock() + 360 -- first auto drop ~6 minutes into daytime play
local r = Random.new()
local onSayAll: ((words: string, color: string?) -> ())? = nil

local function syncAttr()
	local list = {}
	for _, entry in active do
		if not entry.model or entry.model.Parent then
			table.insert(list, {
				id = entry.id,
				x = math.round(entry.pos.X),
				y = math.round(entry.pos.Y),
				z = math.round(entry.pos.Z),
				landed = entry.landed,
			})
		end
	end
	ReplicatedStorage:SetAttribute("Airdrops", HttpService:JSONEncode(list))
end
syncAttr()

local function buildCrate(spawnPos: Vector3): Model
	local buildings = ServerStorage:FindFirstChild("Buildings")
	local src = buildings and buildings:FindFirstChild("StorageCrate")
	local crate: Model
	if src and src:IsA("Model") then
		crate = src:Clone()
	else
		crate = Instance.new("Model")
		local box = Instance.new("Part")
		box.Size = Vector3.new(4.2, 3.0, 3.2)
		box.Color = Color3.fromRGB(235, 134, 42)
		box.Material = Enum.Material.Metal
		box.Anchored = true
		box.Parent = crate
		crate.PrimaryPart = box
	end
	crate.Name = "AirdropCrate"
	crate:SetAttribute("Airdrop", true)
	crate:SetAttribute("Dropped", true)
	crate:PivotTo(CFrame.new(spawnPos))
	for _, d in crate:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = true
			d.CanQuery = true
			if not crate.PrimaryPart then
				crate.PrimaryPart = d
			end
		elseif d:IsA("SurfaceAppearance") then
			d.Color = Color3.fromRGB(255, 148, 52)
		end
	end
	-- Bright beacon ring on top of crate
	local topPart = crate.PrimaryPart :: BasePart
	local beacon = Instance.new("Part")
	beacon.Name = "FlareCap"
	beacon.Size = Vector3.new(1.0, 0.45, 1.0)
	beacon.Color = Color3.fromRGB(255, 110, 32)
	beacon.Material = Enum.Material.Neon
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.CFrame = topPart.CFrame * CFrame.new(0, topPart.Size.Y * 0.5 + 0.25, 0)
	beacon.Parent = crate

	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(255, 126, 48)
	glow.Brightness = 2.6
	glow.Range = 28
	glow.Parent = beacon

	return crate
end

local function attachSmoke(crate: Model)
	local cap = crate:FindFirstChild("FlareCap") :: BasePart?
	local host = cap or crate.PrimaryPart
	if not host then
		return
	end
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "SignalSmoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 92, 42)),
		ColorSequenceKeypoint.new(0.35, Color3.fromRGB(228, 72, 48)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(164, 148, 140)),
	})
	smoke.LightEmission = 0.25
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.4),
		NumberSequenceKeypoint.new(0.4, 5.2),
		NumberSequenceKeypoint.new(1, 10.5),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.18),
		NumberSequenceKeypoint.new(0.75, 0.52),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Lifetime = NumberRange.new(6.5, 9.5)
	smoke.Rate = 14
	smoke.Speed = NumberRange.new(12, 18)
	smoke.SpreadAngle = Vector2.new(8, 8)
	smoke.Acceleration = Vector3.new(1.5, 2.5, 0.8)
	smoke.Parent = host
end

function Airdrops.trigger(nearPos: Vector3?): Vector3
	local origin = nearPos
	if not origin then
		local plrs = Players:GetPlayers()
		for _, p in plrs do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				origin = root.Position
				break
			end
		end
	end
	origin = origin or Vector3.new(0, 112, 0)
	local angle, tx, tz, groundPos
	for _ = 1, 40 do -- somewhere open, not on a roof or in a lake
		angle = r:NextNumber(0, math.pi * 2)
		local dist = if nearPos then r:NextNumber(140, 260) else r:NextNumber(320, 950)
		tx = math.clamp((origin :: Vector3).X + math.cos(angle) * dist, -4200, 4200)
		tz = math.clamp((origin :: Vector3).Z + math.sin(angle) * dist, -4200, 4200)
		groundPos = World.open(tx, tz)
		if groundPos then
			break
		end
	end
	groundPos = groundPos or Vector3.new(tx, Gen.height(tx, tz), tz)
	if onSayAll then
		onSayAll("SUPPLY AIRDROP INCOMING — CHECK YOUR MAP", "green")
	end

	-- Any heading does, as long as it passes over the spot
	local at = groundPos :: Vector3
	nextId += 1
	local dropId = nextId
	folder:SetAttribute("Flight", HttpService:JSONEncode({ x = at.X, y = at.Y, z = at.Z, heading = angle + 1.2, start = workspace:GetServerTimeNow() }))
	task.spawn(function()
		task.wait(Flight.DROP_AT)
		local entry: DropEntry = { id = dropId, pos = at, landed = false, createdAt = os.clock() }
		active[dropId] = entry
		syncAttr()
		task.wait(Flight.FALL)
		local crate = buildCrate(at + Vector3.new(0, 0.1, 0))
		crate.Parent = folder
		attachSmoke(crate)
		entry.model, entry.landed = crate, true
		syncAttr()
		crate.Destroying:Once(function()
			active[dropId] = nil
			syncAttr()
		end)
	end)

	return groundPos
end

function Airdrops.start(sayAll: (words: string, color: string?) -> (), getHour: () -> number, hasPlayers: () -> boolean)
	onSayAll = sayAll
	-- Clients cannot see ServerStorage, so the models they fly go where they can
	local models = Instance.new("Folder")
	models.Name = "AirdropModels"
	for _, name in { "StorageCrate", "CargoPlaneBody", "CargoPlaneWings", "CargoPlaneProp" } do
		local model = ServerStorage.Buildings:FindFirstChild(name)
		if model then
			model:Clone().Parent = models
		end
	end
	models.Parent = ReplicatedStorage
	task.spawn(function()
		while true do
			task.wait(10)
			local now = os.clock()
			-- Expire unlooted airdrops after 25 minutes
			local changed = false
			for id, entry in table.clone(active) do
				local model = entry.model
				if model and (not model.Parent or (now - entry.createdAt) > 1500) then
					model:Destroy()
					active[id] = nil
					changed = true
				end
			end
			if changed then
				syncAttr()
			end
			local hr = getHour()
			if now >= nextAutoDrop and hasPlayers() and hr >= 7 and hr <= 18 then
				nextAutoDrop = now + r:NextNumber(540, 720) -- every 9-12 real minutes in daytime
				Airdrops.trigger(nil)
			end
		end
	end)
end

return Airdrops
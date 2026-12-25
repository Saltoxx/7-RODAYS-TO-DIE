--!strict
-- Daytime Aerial Supply Airdrops: flies a cargo plane overhead, parachutes a glowing orange Supply Crate,
-- ignites a tall red signal flare on touchdown, and publishes active crate coordinates for the World Map & Compass.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local World = require(script.Parent.World)
local Gen = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("TerrainGen"))

local Airdrops = {}

local folder = Instance.new("Folder")
folder.Name = "Airdrops"
folder.Parent = workspace

type DropEntry = { id: number, model: Model, pos: Vector3, landed: boolean, createdAt: number }
local active: { [number]: DropEntry } = {}
local nextId = 0
local nextAutoDrop = os.clock() + 360 -- first auto drop ~6 minutes into daytime play
local r = Random.new()
local onSayAll: ((words: string, color: string?) -> ())? = nil

local function syncAttr()
	local list = {}
	for _, entry in active do
		if entry.model.Parent then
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

local function buildCargoPlane(startCF: CFrame): Model
	local plane = Instance.new("Model")
	plane.Name = "CargoPlane"
	local function part(name: string, size: Vector3, offset: CFrame, color: Color3, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = mat or Enum.Material.Metal
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = true
		p.CFrame = startCF * offset
		p.Parent = plane
		return p
	end
	local olive = Color3.fromRGB(78, 86, 72)
	local dark = Color3.fromRGB(44, 48, 44)
	local body = part("Fuselage", Vector3.new(10, 9, 48), CFrame.identity, olive)
	plane.PrimaryPart = body
	part("Nose", Vector3.new(8, 7, 10), CFrame.new(0, -0.5, -28), dark)
	part("Wing", Vector3.new(68, 1.5, 11), CFrame.new(0, 3, -2), olive)
	part("TailFin", Vector3.new(1.5, 14, 10), CFrame.new(0, 8, 20), olive)
	part("TailWing", Vector3.new(26, 1.2, 6), CFrame.new(0, 2, 22), olive)
	for _, sx in { -18, 18 } do
		part("Engine", Vector3.new(3.5, 3.5, 8), CFrame.new(sx, 1.4, -7), dark)
		local light = Instance.new("PointLight")
		light.Color = if sx < 0 then Color3.fromRGB(255, 64, 52) else Color3.fromRGB(64, 255, 96)
		light.Brightness = 3
		light.Range = 24
		light.Parent = part("NavLight", Vector3.new(1, 1, 1), CFrame.new(sx * 1.85, 3, -4), light.Color, Enum.Material.Neon)
	end
	plane.Parent = folder
	return plane
end

local function buildCrate(spawnPos: Vector3): (Model, Model)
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

	-- Parachute canopy (destroyed on touchdown)
	local chute = Instance.new("Model")
	chute.Name = "Parachute"
	local canopy = Instance.new("Part")
	canopy.Shape = Enum.PartType.Ball
	canopy.Size = Vector3.new(14, 7, 14)
	canopy.Color = Color3.fromRGB(224, 218, 202)
	canopy.Material = Enum.Material.Fabric
	canopy.Anchored = true
	canopy.CanCollide = false
	canopy.CanQuery = false
	canopy.CFrame = CFrame.new(spawnPos + Vector3.new(0, 12, 0))
	canopy.Parent = chute
	chute.PrimaryPart = canopy
	for _, ox in { -3.5, 3.5 } do
		for _, oz in { -3.5, 3.5 } do
			local cord = Instance.new("Part")
			cord.Size = Vector3.new(0.15, 11.5, 0.15)
			cord.Color = Color3.fromRGB(90, 86, 78)
			cord.Anchored = true
			cord.CanCollide = false
			cord.CanQuery = false
			cord.CFrame = CFrame.lookAt(spawnPos + Vector3.new(ox * 0.5, 6, oz * 0.5), spawnPos + Vector3.new(ox, 11, oz)) * CFrame.Angles(math.pi / 2, 0, 0)
			cord.Parent = chute
		end
	end
	crate.Parent = folder
	chute.Parent = folder
	return crate, chute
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
	local dropY = groundPos.Y + 260

	if onSayAll then
		onSayAll("SUPPLY AIRDROP INCOMING — CHECK YOUR MAP", "green")
	end

	-- Fly cargo plane overhead along a random heading passing right over (tx, dropY + 55, tz)
	local flyDir = Vector3.new(math.cos(angle + 1.2), 0, math.sin(angle + 1.2)).Unit
	local planeY = dropY + 55
	local planeStart = Vector3.new(tx, planeY, tz) - flyDir * 1400
	local planeEnd = Vector3.new(tx, planeY, tz) + flyDir * 1400
	local planeCF = CFrame.lookAt(planeStart, planeEnd)
	local plane = buildCargoPlane(planeCF)

	nextId += 1
	local dropId = nextId
	task.spawn(function()
		local speed = 260
		local totalDist = (planeEnd - planeStart).Magnitude
		local dropAtDist = totalDist * 0.5
		local traveled = 0
		local released = false

		while traveled < totalDist and plane.Parent do
			local dt = RunService.Heartbeat:Wait()
			traveled += speed * dt
			local curPos = planeStart + flyDir * traveled
			plane:PivotTo(CFrame.lookAt(curPos, planeEnd))
			if not released and traveled >= dropAtDist then
				released = true
				local cratePos = Vector3.new(tx, dropY, tz)
				local crate, chute = buildCrate(cratePos)
				local entry: DropEntry = { id = dropId, model = crate, pos = cratePos, landed = false, createdAt = os.clock() }
				active[dropId] = entry
				syncAttr()

				task.spawn(function()
					-- Smooth parachute descent to ground
					local y = dropY
					local targetY = groundPos.Y + 0.1
					while y > targetY and crate.Parent do
						local stepDt = RunService.Heartbeat:Wait()
						y = math.max(targetY, y - 24 * stepDt)
						local sway = math.sin(os.clock() * 2.1) * 0.06
						local cf = CFrame.new(tx, y, tz) * CFrame.Angles(sway, 0, sway * 0.8)
						crate:PivotTo(cf)
						if chute.Parent then
							chute:PivotTo(cf * CFrame.new(0, 12, 0))
						end
						entry.pos = Vector3.new(tx, y, tz)
					end
					if chute.Parent then
						chute:Destroy()
					end
					if crate.Parent then
						crate:PivotTo(CFrame.new(tx, targetY, tz))
						-- Align flare cap neatly on top after landing
						local cap = crate:FindFirstChild("FlareCap") :: BasePart?
						local primary = crate.PrimaryPart
						if cap and primary then
							cap.CFrame = primary.CFrame * CFrame.new(0, primary.Size.Y * 0.5 + 0.25, 0)
						end
						attachSmoke(crate)
						entry.landed = true
						entry.pos = Vector3.new(tx, targetY, tz)
						syncAttr()
						crate.Destroying:Once(function()
							active[dropId] = nil
							syncAttr()
						end)
					else
						active[dropId] = nil
						syncAttr()
					end
				end)
			end
		end
		if plane.Parent then
			plane:Destroy()
		end
	end)

	return groundPos
end

function Airdrops.start(sayAll: (words: string, color: string?) -> (), getHour: () -> number, hasPlayers: () -> boolean)
	onSayAll = sayAll
	task.spawn(function()
		while true do
			task.wait(10)
			local now = os.clock()
			-- Expire unlooted airdrops after 25 minutes
			local changed = false
			for id, entry in table.clone(active) do
				if not entry.model.Parent or (now - entry.createdAt) > 1500 then
					if entry.model.Parent then
						entry.model:Destroy()
					end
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
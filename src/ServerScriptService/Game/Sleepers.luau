--!strict
-- Sleeper POIs, Locked Safes & End-Loot Stashes, Lockpicking, and Timed Charge (C4) Breaching.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Town = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Town"))
local World = require(script.Parent.World)

local Sleepers = {}

local populated: { [Instance]: boolean } = {}
local r = Random.new()

local function markLocked(model: Model, tier: number)
	model:SetAttribute("Locked", true)
	model:SetAttribute("LockTier", tier)
	model:SetAttribute("StashBonus", tier * 15)
end

-- Spawns a high-value Locked End-Loot Stash (used by Infested POI quests & high-tier buildings).
function Sleepers.spawnEndStash(at: Vector3, tier: number, label: string?): Model
	local buildings = ServerStorage:WaitForChild("Buildings")
	local src = buildings:FindFirstChild("WeaponCrate") or buildings:FindFirstChild("Safe") or buildings:FindFirstChild("StorageCrate")
	assert(src and src:IsA("Model"), "Missing WeaponCrate/Safe model for End-Loot Stash")
	local m = src:Clone()
	m.Name = "WeaponCrate"
	m:PivotTo(CFrame.new(World.ground(at + Vector3.new(0, 3, 0), {})))
	local primary = m:FindFirstChildWhichIsA("BasePart", true)
	if primary then
		primary.Anchored = true
		m.PrimaryPart = primary
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 206, 76)
		pl.Brightness = 2.5
		pl.Range = 20
		pl.Parent = primary
		local bb = Instance.new("BillboardGui")
		bb.Name = "LockBadge"
		bb.Size = UDim2.fromOffset(200, 30)
		bb.StudsOffset = Vector3.new(0, 3.2, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 75
		bb.Parent = primary
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Color3.fromRGB(24, 22, 18)
		lbl.BackgroundTransparency = 0.2
		lbl.Text = label or `LOCKED END-LOOT STASH (T{tier})`
		lbl.TextColor3 = Color3.fromRGB(255, 214, 78)
		lbl.Font = Enum.Font.Oswald
		lbl.TextScaled = true
		lbl.Parent = bb
	end
	markLocked(m, tier)
	m:SetAttribute("EndLootStash", true)
	m.Parent = workspace
	return m
end

-- Lazily locks world Safes & populates nearby Sleeper zombies guarding POI interiors.
function Sleepers.start(spawnZ: (kind: string?, at: Vector3, opts: any) -> Model?)
	task.spawn(function()
		while true do
			task.wait(4)
			local players = Players:GetPlayers()
			if #players == 0 then
				continue
			end
			for _, city in Town.CITIES do
				local cityFolder = workspace:FindFirstChild(city.id)
				if not cityFolder then
					continue
				end
				-- Only populate safes/sleepers in cities that have a nearby player
				local nearAny = false
				for _, p in players do
					local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
					if root and (root.Position - Vector3.new(city.x, root.Position.Y, city.z)).Magnitude < 280 then
						nearAny = true
						break
					end
				end
				if not nearAny then
					continue
				end
				local countThisPass = 0
				for _, desc in cityFolder:GetDescendants() do
					if countThisPass >= 4 then
						break
					end
					if desc:IsA("Model") and not populated[desc] and (desc.Name == "Safe" or desc.Name == "WeaponCrate") then
						local pos = desc:GetPivot().Position
						local closePlayer = false
						for _, p in players do
							local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
							if root and (root.Position - pos).Magnitude < 165 then
								closePlayer = true
								break
							end
						end
						if closePlayer then
							populated[desc] = true
							countThisPass += 1
							-- Lock Safes (100%) and 45% of WeaponCrates so Lockpicks & C4 have constant value
							if desc.Name == "Safe" or r:NextNumber() < 0.45 then
								markLocked(desc, math.clamp(city.skulls, 1, 5))
							end
							-- Spawn 2-3 dormant Sleeper zombies guarding this room/building
							local nSleepers = r:NextInteger(2, 3)
							for _ = 1, nSleepers do
								local ang = r:NextNumber(0, math.pi * 2)
								local dist = r:NextNumber(5, 16)
								local spot = Vector3.new(pos.X + math.cos(ang) * dist, pos.Y + 2, pos.Z + math.sin(ang) * dist)
								spawnZ(nil, spot, { skulls = city.skulls, sleeper = true })
							end
						end
					end
				end
			end
		end
	end)
end

-- Attempts to pick a Locked Safe or End-Loot Stash quietly with a Lockpick.
-- Returns (unlocked: boolean, brokePick: boolean, msg: string)
function Sleepers.tryLockpick(target: Instance, skillBonus: number): (boolean, boolean, string)
	if target:GetAttribute("Locked") ~= true then
		return true, false, "Already unlocked"
	end
	local tier = (target:GetAttribute("LockTier") :: number?) or 1
	local chance = math.clamp(0.72 - (tier - 1) * 0.08 + skillBonus * 0.06, 0.3, 0.96)
	if r:NextNumber() <= chance then
		target:SetAttribute("Locked", false)
		local badge = target:FindFirstChild("LockBadge", true)
		if badge then
			badge:Destroy()
		end
		return true, false, "Lock picked cleanly! Safe unlocked"
	end
	return false, true, "Lockpick snapped! Try again (made a metallic click)"
end

-- Blows open any Locked Safe / End-Loot Stash within radius (used by Timed Charge C4 & Rockets).
function Sleepers.breachNear(pos: Vector3, radius: number): number
	local opened = 0
	local params = OverlapParams.new()
	params.MaxParts = 160
	local seen: { [Model]: boolean } = {}
	for _, part in workspace:GetPartBoundsInRadius(pos, radius, params) do
		local m = part:FindFirstAncestorOfClass("Model")
		if m and not seen[m] and m:GetAttribute("Locked") == true then
			seen[m] = true
			m:SetAttribute("Locked", false)
			local badge = m:FindFirstChild("LockBadge", true)
			if badge then
				badge:Destroy()
			end
			opened += 1
		end
	end
	return opened
end

return Sleepers

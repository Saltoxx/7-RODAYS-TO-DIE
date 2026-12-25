-- Studio command bar, Edit mode, once the clean models are imported and only with the owner's OK: puts them where the old ones stand.
-- 1. run with STEP = 1 (sets the old store pieces aside)   2. Town.prepare(the imported models)   3. run with STEP = 2 (swaps every placed copy)
local STEP = 1
local NOW = { -- old name -> clean model that takes its place; the first nine keep their names
	SpikeTrap = "SpikeTrap",
	Palisade = "Palisade",
	NailBat = "NailBat",
	WoodenClub = "WoodenClub",
	FireAxe = "FireAxe",
	HuntingKnife = "HuntingKnife",
	Machete = "Machete",
	Spear = "Spear",
	Crowbar = "Crowbar",
	PillBottle = "BandageRoll",
	MedicineCabinet = "FirstAidCabinet",
}
local ServerStorage = game:GetService("ServerStorage")

-- old and new are store pieces, both modelled round the same origin, so the new part keeps the old one's place on the floor or wall
local function swap(root: Instance, was: string, now: string, old: BasePart, new: BasePart): number
	local n = 0
	for _, part in root:GetDescendants() do
		if part.Name == was and part:IsA("BasePart") and (part :: any).MeshId == (old :: any).MeshId then
			local fresh = new:Clone()
			fresh.CFrame = part.CFrame * old.CFrame:Inverse() * new.CFrame
			fresh.Anchored = part.Anchored
			local holder = part.Parent :: Instance
			fresh.Parent = holder
			if holder:IsA("Model") and holder.Name == was then
				holder.Name = now
			end
			part:Destroy()
			n += 1
		end
	end
	return n
end

local store = ServerStorage.Buildings
local aside = ServerStorage:FindFirstChild("RetiredPieces") or Instance.new("Folder")
aside.Name = "RetiredPieces"
aside.Parent = ServerStorage
if STEP == 1 then
	for was in NOW do
		if store:FindFirstChild(was) and not aside:FindFirstChild(was) then
			store[was].Parent = aside
		end
	end
else
	for was, now in NOW do
		assert(aside:FindFirstChild(was) and store:FindFirstChild(now), `{was}: run step 1, then import {now}`)
	end
	for was, now in NOW do
		for _, root in { workspace, ServerStorage:FindFirstChild("GeminiOriginals_2026-12-24") } do
			print(was, "->", now, root.Name, swap(root, was, now, aside[was][was], store[now][now]))
		end
	end
end

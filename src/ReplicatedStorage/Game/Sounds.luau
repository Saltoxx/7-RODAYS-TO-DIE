--!strict
-- Sound effects, all from Roblox's licensed Pro Sound Effects library.
local Debris = game:GetService("Debris")

-- ids to pick from, volume, how far the pitch wanders
local LIST: { [string]: { any } } = {
	swing = { { 9126229124 }, 0.35, 0.1 },
	wood = { { 9120950231, 9120946512 }, 0.8, 0.12 },
	stone = { { 9118629282, 9118629291, 9118622424 }, 0.8, 0.1 },
	metal = { { 9116649209 }, 0.6, 0.12 },
	flesh = { { 9113502506 }, 0.8, 0.12 },
	dirt = { { 9120950762 }, 0.6, 0.12 },
	grab = { { 9113248672 }, 0.4, 0.08 },
	cloth = { { 9113482967 }, 0.5, 0.05 },
	drink = { { 9114171957 }, 0.5, 0.05 },
	open = { { 9113658569 }, 0.45, 0.08 },
	fall = { { 9120871246 }, 1, 0.05 },
	crash = { { 9120796401 }, 0.7, 0.08 },
	reload = { { 9116684884 }, 0.35, 0.05 },
	dry = { { "rbxasset://sounds/clickfast.wav" }, 0.7, 0 },
	-- shortcut: slams standing in for gunfire, swap for real shots once the files in upload_guns are uploaded
	pistol = { { 9125675096 }, 0.9, 0.06, 1.9 },
	rifle = { { 9125675123 }, 1, 0.05, 1.5 },
	shotgun = { { 9125675123 }, 1, 0.05, 1.1 },
	headshot = { { 9113502506 }, 0.95, 0.06, 1.45 },
	-- Pro Sound Effects human-generated guttural growls/roars for zombie vocals
	zIdle = { { 9114624345, 9114624343, 9114624494, 9114624510 }, 0.42, 0.1, 0.78 },
	zAlert = { { 9114624507, 9114624779, 9114624768 }, 0.68, 0.08, 0.96 },
	zAttack = { { 9114625030, 9114624774 }, 0.76, 0.08, 1.06 },
	zDeath = { { 9114625039, 9114625042, 9113980319 }, 0.72, 0.08, 0.7 },
	zHurt = { { 9114625030, 9114624510 }, 0.55, 0.12, 1.12 },
}

local Sounds = {}

function Sounds.play(name: string, on: Instance, speed: number?)
	local spec = LIST[name]
	local sound = Instance.new("Sound")
	local id = spec[1][math.random(#spec[1])]
	sound.SoundId = if type(id) == "number" then `rbxassetid://{id}` else id
	sound.Volume = spec[2]
	sound.PlaybackSpeed = (spec[4] or 1) * (speed or 1) * (1 + (math.random() * 2 - 1) * spec[3])
	sound.RollOffMaxDistance = if spec[4] then 900 else 140
	sound.RollOffMinDistance = if spec[4] then 25 else 8
	sound.Parent = on
	sound:Play()
	Debris:AddItem(sound, 5)
end

function Sounds.at(name: string, where: Vector3)
	local spot = Instance.new("Attachment")
	spot.Position = where
	spot.Parent = workspace.Terrain
	Sounds.play(name, spot)
	Debris:AddItem(spot, 5)
end

return Sounds

--!strict
-- Sound effects: verified Creator Store & Pro Sound Effects audio IDs.
local Debris = game:GetService("Debris")

-- { ids, volume, pitchWander, baseSpeed, maxDist?, minDist? }
local LIST: { [string]: { any } } = {
	swing = { { 9126229124 }, 0.35, 0.1 },
	wood = { { 9120950231, 9120946512 }, 0.8, 0.12 },
	stone = { { 9118629282, 9118629291, 9118622424 }, 0.8, 0.1 },
	metal = { { 9116649209 }, 0.6, 0.12 },
	body = { { 9120950762 }, 0.62, 0.12, 0.85 },
	dirt = { { 9120950762 }, 0.6, 0.12 },
	grab = { { 9113248672 }, 0.4, 0.08 },
	cloth = { { 9113482967 }, 0.5, 0.05 },
	drink = { { 9114171957 }, 0.5, 0.05 },
	open = { { 9113658569 }, 0.45, 0.08 },
	fall = { { 9120871246 }, 1, 0.05 },
	crash = { { 9120796401 }, 0.7, 0.08 },
	reload = { { 9116684884 }, 0.38, 0.05 },
	dry = { { "rbxasset://sounds/clickfast.wav" }, 0.7, 0 },
	-- Realistic firearms (distinct crack/echo per weapon + 12-gauge pump action)
	pistol = { { 74125264456927, 131330416794191 }, 0.85, 0.04, 1.0, 650, 22 },
	ar = { { 136984740307266, 123748213712071, 118843809927978 }, 0.82, 0.04, 1.0, 850, 25 },
	rifle = { { 138672828364363, 106910339986503, 72929814673558 }, 0.95, 0.03, 1.0, 1000, 30 },
	shotgun = { { 108085824535602, 95534042601317, 87180444104372 }, 0.95, 0.04, 1.0, 850, 25 },
	pumpBack = { { 110716393748016 }, 0.48, 0.04, 1.0, 60, 6 },
	pumpFwd = { { 120806763706176 }, 0.48, 0.04, 1.0, 60, 6 },
	headshot = { { 9120950762 }, 0.8, 0.05, 1.2 },
	boom = { { "rbxasset://sounds/impact_explosion_03.mp3" }, 1, 0.06, 0.9, 700, 25 },
	siren = { { 9113073796 }, 0.4, 0 },
	-- These go round and round: Sounds.loop
	birds = { { 9112832288 }, 3, 0 }, -- loud numbers for very quiet recordings
	crickets = { { 9112764040 }, 5, 0 },
	fire = { { 84505057446001 }, 1.4, 0, 1, 45, 5 },
	engine = { { 9112919458 }, 0.55, 0, 1, 180, 8 },
	-- Zombie voices
	zIdle = { { 124269425115386, 85186638999477, 138338177111300 }, 0.34, 0.08, 0.95, 95, 10 },
	zIdleF = { { 116778604310831, 92425694012167 }, 0.34, 0.08, 1.0, 95, 10 },
	zAlert = { { 97961022189695, 135969410651260, 117918376608216 }, 0.52, 0.06, 0.96, 120, 12 },
	zAttack = { { 128077045060042, 108854006084846, 79737218934410 }, 0.58, 0.08, 0.98, 95, 10 },
	zHurt = { { 128077045060042, 108854006084846 }, 0.34, 0.08, 1.05, 85, 10 },
	zDeath = { { 135398262382479 }, 0.56, 0.08, 0.95, 105, 12 },
	zDeathHeavy = { { 136933970839020 }, 0.65, 0.06, 0.88, 130, 14 },
}

local Sounds = {}

local function make(spec: { any }, on: Instance, speed: number): Sound
	local sound = Instance.new("Sound")
	local id = spec[1][math.random(#spec[1])]
	sound.SoundId = if type(id) == "number" then `rbxassetid://{id}` else id
	sound.Volume = spec[2]
	sound.PlaybackSpeed = (spec[4] or 1) * speed * (1 + (math.random() * 2 - 1) * spec[3])
	sound.RollOffMaxDistance = spec[5] or 140
	sound.RollOffMinDistance = spec[6] or 8
	sound.Parent = on
	return sound
end

function Sounds.play(name: string, on: Instance, speed: number?): Sound?
	local spec = LIST[name]
	if not spec then
		return nil
	end
	local sound = make(spec, on, speed or 1)
	sound:Play()
	Debris:AddItem(sound, 6)
	return sound
end

-- A sound that keeps going, already playing.
function Sounds.loop(name: string, on: Instance, speed: number?): Sound
	local sound = make(LIST[name], on, speed or 1)
	sound.Name = name
	sound.Looped = true
	sound.Playing = true
	return sound
end

function Sounds.at(name: string, where: Vector3)
	local spot = Instance.new("Attachment")
	spot.Position = where
	spot.Parent = workspace.Terrain
	Sounds.play(name, spot)
	Debris:AddItem(spot, 6)
end

return Sounds

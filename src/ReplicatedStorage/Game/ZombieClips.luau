--!strict
-- Plays the published clips of the blocky zombie models (ServerStorage.Zombies) on each client, and keeps the boxes that
-- shots land on where the limbs are. The clips themselves are kept in ServerStorage.ZombieClips.
local ZombieClips = {}

type Swing = { string | number } -- clip, and the second in it at which the blow lands
type Set = {
	clips: { [string]: number },
	walk: number, -- studs a second the feet are made for
	run: number,
	swings: { Swing },
	special: { any }?, -- clip, second to start from, seconds to play
}

local SETS: { [string]: Set } = {
	drifter = {
		clips = { Idle = 117858908326667, Walk = 123629749475043, Run = 89580228274534, Attack = 102431943213894, Hit = 132717509924990, Death = 132582745823115 }, -- falls the way the farmer does
		walk = 4, run = 14, swings = { { "Attack", 0.62 } },
	},
	farmer = {
		clips = { Idle = 133515178111247, Walk = 132067926405255, Run = 101960545185205, Attack = 135685114595823, Hit = 132717509924990, Death = 132582745823115 },
		walk = 4, run = 15, swings = { { "Attack", 0.8 } },
	},
	neighbor = {
		clips = { Idle = 112348459612691, Walk = 80632797321776, Run = 112086147955415, Attack = 74539892705815, Attack2 = 75119307859888, Hit = 107727277964208, Death = 127699783621593 },
		walk = 4, run = 14, swings = { { "Attack", 0.58 }, { "Attack2", 0.54 } },
	},
	bloater = {
		clips = { Idle = 96785078174481, Walk = 138883830800260, Run = 129281543890837, Attack = 71962665127472, AttackSwipe = 121251172230522, Hit = 113649486376565, Death = 92946090621983 },
		walk = 3, run = 11, swings = { { "Attack", 0.78 }, { "AttackSwipe", 0.56 } },
	},
	cop = {
		clips = { Idle = 94340978068975, Walk = 93703040106887, Run = 128571803879710, Attack = 77935305470599, Spit = 78577075759777, Hit = 114981035708623, Death = 82110936064412 },
		walk = 3, run = 14, swings = { { "Attack", 0.62 } }, special = { "Spit", 1.05, 0.9 },
	},
	spider = {
		clips = { Idle = 82574593512919, Walk = 131301891664425, Run = 98273470825026, Attack = 72942743739610, Hit = 139470754217783, Death = 118636873915068 },
		walk = 4, run = 18, swings = { { "Attack", 1.12 } }, special = { "Attack", 0.5, 1.1 },
	},
	screamer = {
		clips = { Idle = 88773643145675, Walk = 125041538557111, Run = 89033262586400, Attack = 129619492098296, Scream = 99029812907270, Hit = 110440288206688, Death = 109773118699672 },
		walk = 5, run = 16, swings = { { "Attack", 0.56 } }, special = { "Scream", 1.1, 1.8 },
	},
	demolisher = {
		clips = { Idle = 76762740876418, Walk = 140406470000551, Run = 113115275235262, Attack = 99451505771232, Slam = 96530738451051, Hit = 127857733095221, Death = 83012418151379 },
		walk = 4, run = 15, swings = { { "Attack", 0.95 }, { "Slam", 1.4 } },
	},
}
local SWING_SPEED = 1.25
local FALL = 1.8 -- seconds to be down in: the body starts to fade at 2

local Rig = {}
Rig.__index = Rig

export type Rig = typeof(setmetatable({} :: {
	set: Set,
	tracks: { [string]: AnimationTrack },
	moving: string?,
	act: AnimationTrack?, -- a swing or a special, and when it lets go
	actEnds: number,
	fell: number?,
	root: BasePart,
	boxes: { { joint: Motor6D, bone: Bone } },
}, Rig))

-- nil for a zombie that is built from parts.
function ZombieClips.rig(model: Model, id: string): Rig?
	local set = SETS[id]
	if not set or not model:GetAttribute("Rigged") then
		return nil
	end
	local hum = model:WaitForChild("Humanoid", 3)
	local animator = hum and hum:WaitForChild("Animator", 3) :: Animator?
	local root = model:WaitForChild("RootPart", 3) :: BasePart?
	if not animator or not root or not model.Parent then
		return nil
	end
	local tracks = {}
	for name, asset in set.clips do
		local clip = Instance.new("Animation")
		clip.AnimationId = `rbxassetid://{asset}`
		tracks[name] = animator:LoadAnimation(clip)
	end
	local boxes = {}
	for _, box in model:GetChildren() do
		local joint = box:FindFirstChildOfClass("Motor6D")
		local bone = joint and root:FindFirstChild(joint.Name, true)
		if joint and bone and bone:IsA("Bone") then
			table.insert(boxes, { joint = joint, bone = bone })
		end
	end
	return setmetatable({ set = set, tracks = tracks, moving = nil, act = nil, actEnds = 0, fell = nil, root = root, boxes = boxes }, Rig) :: any
end

function Rig.move(self: Rig, speed: number)
	local set = self.set
	local middle = (set.walk + set.run) / 2 + (if self.moving == "Run" then -1 else 1) -- not back and forth at the border
	local want = if speed < 0.6 then "Idle" elseif speed < middle then "Walk" else "Run"
	if want ~= self.moving then
		if self.moving then
			self.tracks[self.moving]:Stop(0.2)
		end
		self.moving = want
		self.tracks[want]:Play(0.2)
	end
	if want ~= "Idle" then
		self.tracks[want]:AdjustSpeed(math.clamp(speed / (if want == "Walk" then set.walk else set.run), 0.4, 1.9))
	end
end

local function perform(self: Rig, name: string, from: number, seconds: number, speed: number)
	if self.act then
		self.act:Stop(0.1)
	end
	local track = self.tracks[name]
	track:Play(0.1, 1, speed)
	track.TimePosition = from
	self.act, self.actEnds = track, os.clock() + seconds
end

-- The blow lands `windup` seconds from now, when the server deals the damage.
function Rig.swing(self: Rig, windup: number)
	local swing = self.set.swings[math.random(#self.set.swings)]
	perform(self, swing[1] :: string, math.max(0, swing[2] :: number - windup * SWING_SPEED), windup + 0.35, SWING_SPEED)
end

function Rig.special(self: Rig)
	local s = self.set.special
	if s then
		perform(self, s[1], s[2], s[3], 1)
	end
end

function Rig.flinch(self: Rig)
	self.tracks.Hit:Play(0.05)
end

function Rig.fall(self: Rig)
	if not self.fell then
		self.fell = os.clock()
		self.tracks.Death:Play(0.1)
	end
	local track = self.tracks.Death
	if track.Length > 0 then -- stays down: a clip that ends would stand them up again
		track:AdjustSpeed(if track.TimePosition > track.Length - 0.08 then 0 else math.max(1, track.Length / FALL))
	end
end

function Rig.step(self: Rig)
	if self.act and os.clock() > self.actEnds then
		self.act:Stop(0.25)
		self.act = nil
	end
	local base = self.root.CFrame
	for _, b in self.boxes do
		b.joint.Transform = (base * b.joint.C0):ToObjectSpace(b.bone.TransformedWorldCFrame)
	end
end

return ZombieClips

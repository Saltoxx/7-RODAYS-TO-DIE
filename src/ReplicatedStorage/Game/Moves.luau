--!strict
-- How held things move: swings, reloads, bolts and pumps, and what hands do with food, throwables and building pieces.
-- Only numbers and the sums that join them. Hands draws the result, from the eye (Moves.view) and on a body (Moves.body).
local rad = math.rad

local Moves = {}

local function turn(x: number, y: number, z: number, pitch: number?, yaw: number?, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(rad(pitch or 0), rad(yaw or 0), rad(roll or 0))
end
local REST = CFrame.identity
local v = Vector3.new

-- Every track is a list of { share of the time, value..., ease }. "in" gathers speed (a blow), "out" loses it (a stop), otherwise both.
local function eased(share: number, way: string?): number
	return if way == "in" then share ^ 2.4 elseif way == "out" then 1 - (1 - share) ^ 2.4 else share * share * (3 - 2 * share)
end
local function between(keys: { { any } }, t: number): ({ any }, { any }, number)
	for i = 2, #keys do
		if t <= keys[i][1] then
			local from, to = keys[i - 1], keys[i]
			return from, to, eased(math.clamp((t - from[1]) / (to[1] - from[1]), 0, 1), to.ease)
		end
	end
	local last = keys[#keys]
	return last, last, 1
end
local function along(keys: { { any } }, t: number): CFrame
	local from, to, share = between(keys, t)
	return from[2]:Lerp(to[2], share)
end

-- SWINGS. An offset from the resting hold. Every one lands at 0.42, which is when the hit is sent (Moves.CONTACT).
Moves.CONTACT = 0.42
local OVERHEAD = { -- straight down: axes, picks and hammers bite and stick for a moment
	{ 0, REST },
	{ 0.27, turn(0.02, 0.36, 0.24, 46, -6, -10), ease = "out" },
	{ 0.42, turn(-0.2, -0.1, -0.5, -66, 6, 8), ease = "in" },
	{ 0.56, turn(-0.21, -0.14, -0.48, -70, 7, 8) },
	{ 1, REST },
}
local SWIPE = { -- down across, from the right shoulder
	{ 0, REST },
	{ 0.26, turn(0.26, 0.28, 0.2, 32, -24, -34), ease = "out" },
	{ 0.42, turn(-0.3, -0.06, -0.44, -54, 22, 30), ease = "in" },
	{ 0.6, turn(-0.56, -0.34, -0.2, -72, 40, 48), ease = "out" },
	{ 1, REST },
}
local SWIPE_BACK = { -- and the next one back up from the left
	{ 0, REST },
	{ 0.26, turn(-0.5, 0.1, 0.02, 14, 40, 52), ease = "out" },
	{ 0.42, turn(0, 0.02, -0.5, -56, -8, -18), ease = "in" },
	{ 0.6, turn(0.3, 0.06, -0.24, -62, -34, -50), ease = "out" },
	{ 1, REST },
}
local SLASH = { -- a blade lies flat and goes right across
	{ 0, REST },
	{ 0.24, turn(0.24, 0.12, 0.12, 6, -34, -58), ease = "out" },
	{ 0.42, turn(-0.16, 0.02, -0.5, -10, 62, -78), ease = "in" },
	{ 0.58, turn(-0.56, -0.1, -0.24, -14, 112, -82), ease = "out" },
	{ 1, REST },
}
local SLASH_BACK = {
	{ 0, REST },
	{ 0.24, turn(-0.52, 0.08, 0, 4, 30, 64), ease = "out" },
	{ 0.42, turn(-0.08, 0.04, -0.5, -10, -62, 76), ease = "in" },
	{ 0.58, turn(0.28, -0.04, -0.2, -14, -108, 80), ease = "out" },
	{ 1, REST },
}
local STAB = { -- a knife is held upright, so it tips over as it goes in
	{ 0, REST },
	{ 0.26, turn(0.06, -0.02, 0.3, -26, -6, 0), ease = "out" },
	{ 0.42, turn(-0.26, 0.06, -0.74, -58, 2, -6), ease = "in" },
	{ 0.54, turn(-0.26, 0.05, -0.7, -58, 6, 14) },
	{ 1, REST },
}
local LUNGE = { -- a spear is pointing already
	{ 0, REST },
	{ 0.28, turn(0.06, 0.06, 0.5, -8, -4, 0), ease = "out" },
	{ 0.42, turn(-0.2, 0.12, -0.92, -16, 6, -4), ease = "in" },
	{ 0.54, turn(-0.2, 0.1, -0.84, -15, 6, 8) },
	{ 1, REST },
}
local DIG = { -- in, then the handle goes down and the load comes up and over the shoulder
	{ 0, REST },
	{ 0.24, turn(0.04, 0.3, 0.36, 12, -4, 0), ease = "out" },
	{ 0.42, turn(-0.14, 0, -0.6, -14, 4, 0), ease = "in" },
	{ 0.54, turn(-0.12, -0.04, -0.54, -10, 4, 0) },
	{ 0.72, turn(-0.02, 0.16, -0.3, 34, 14, 24), ease = "out" },
	{ 1, REST },
}
local DRILL = {
	{ 0, REST },
	{ 0.42, turn(0.01, 0.015, -0.09, 0.8, 0.6, 1.5) },
	{ 0.75, turn(-0.01, -0.01, 0.02, -0.5, -0.4, -1) },
	{ 1, REST },
}
local SMASH = { -- the power attack: right up over the head and through
	{ 0, REST },
	{ 0.31, turn(-0.06, 0.52, 0.34, 68, -4, -6), ease = "out" },
	{ 0.42, turn(-0.24, -0.14, -0.6, -74, 6, 8), ease = "in" },
	{ 0.6, turn(-0.26, -0.3, -0.5, -86, 8, 10), ease = "out" },
	{ 1, REST },
}
local STYLES: { [string]: { { { any } } } } = { -- more than one: they take turns
	overhead = { OVERHEAD },
	swipe = { SWIPE, SWIPE_BACK },
	slash = { SLASH, SLASH_BACK },
	knife = { STAB, SLASH },
	lunge = { LUNGE },
	dig = { DIG },
	drill = { DRILL },
}
-- n: how many swings went before this one.
function Moves.swing(item: any, t: number, n: number, power: boolean?): CFrame
	if t < 0 or t >= 1 then
		return REST
	end
	local list = STYLES[item.style or "swipe"]
	if power and not item.thrust then
		return along(SMASH, t)
	end
	local at = along(list[n % #list + 1], t)
	return if power then CFrame.new(at.Position * 1.35) * at.Rotation else at
end

-- RELOADS, and what is worked by hand or by the gun itself after a shot. gun: offset of the weapon. left and right: { time, share, offset }, where share
-- is how far the left hand has gone from its grip to item.mag, and offset is where it is from there, along the gun. carry: shown in that hand between
-- two times. part: the gun's own part that the left hand carries between two times, and where the hand is when that part is home.
-- open: how far the action is open, 0 shut and 1 right back. swung: the same for a cylinder. A turning bolt goes up in the first half and back in the second.
type Work = { gun: { { any } }?, left: { { any } }?, right: { { any } }?, carry: { any }?, part: { any }?, open: { { any } }?, swung: { { any } }? }
local LOADS: { [string]: Work } = {
	mag = { -- out with the old one, in with the new one, a slap, and the slide or bolt
		gun = {
			{ 0, REST },
			{ 0.12, turn(-0.06, 0.2, -0.04, 20, 12, -34) }, -- rolled over, so the magazine is in sight
			{ 0.24, turn(-0.06, 0.16, -0.02, 23, 13, -36) },
			{ 0.6, turn(-0.06, 0.2, -0.04, 20, 12, -34) },
			{ 0.65, turn(-0.06, 0.26, -0.04, 23, 12, -32), ease = "in" },
			{ 0.8, turn(-0.04, 0.08, 0, 9, 6, -10) },
			{ 0.88, turn(-0.04, 0.08, 0.06, 12, 6, -10), ease = "in" },
			{ 1, REST },
		},
		left = {
			{ 0, 0, v(0, 0, 0) },
			{ 0.14, 1, v(0, 0, 0) },
			{ 0.2, 1, v(0, 0, 0) },
			{ 0.36, 1, v(-0.3, -0.95, 0.45), ease = "in" },
			{ 0.42, 1, v(-0.3, -0.95, 0.45) },
			{ 0.57, 1, v(0, -0.16, 0.02), ease = "out" },
			{ 0.65, 1, v(0, 0.02, 0), ease = "in" },
			{ 0.78, 1, v(-0.12, 0.62, 0.06) },
			{ 0.88, 1, v(-0.12, 0.62, 0.34), ease = "in" },
			{ 1, 0, v(0, 0, 0) },
		},
		part = { "Mag", 0.17, 0.65, v(0, 0, 0) },
		open = { { 0.79, 0 }, { 0.88, 1, ease = "in" }, { 0.9, 1 }, { 0.93, 0, ease = "in" } },
	},
	shells = { -- thumbed in one at a time, then pumped
		gun = {
			{ 0, REST },
			{ 0.1, turn(-0.08, 0.2, -0.02, 18, 16, -46) },
			{ 0.78, turn(-0.08, 0.2, -0.02, 18, 16, -46) },
			{ 0.86, turn(-0.02, -0.02, 0.02, 5, 4, 6) },
			{ 0.92, turn(-0.02, -0.02, 0.1, 8, 4, 6), ease = "in" },
			{ 1, REST },
		},
		left = {
			{ 0, 0, v(0, 0, 0) },
			{ 0.12, 1, v(-0.24, -0.62, 0.34) },
			{ 0.21, 1, v(0, 0, 0.08), ease = "out" },
			{ 0.25, 1, v(0, 0.03, -0.1) },
			{ 0.34, 1, v(-0.24, -0.62, 0.34) },
			{ 0.43, 1, v(0, 0, 0.08), ease = "out" },
			{ 0.47, 1, v(0, 0.03, -0.1) },
			{ 0.56, 1, v(-0.24, -0.62, 0.34) },
			{ 0.65, 1, v(0, 0, 0.08), ease = "out" },
			{ 0.7, 1, v(0, 0.03, -0.1) },
			{ 0.83, 0, v(0, 0, 0) },
			{ 0.89, 0, v(0, 0, 0.31), ease = "in" },
			{ 0.95, 0, v(0, 0, 0), ease = "in" },
			{ 1, 0, v(0, 0, 0) },
		},
		open = { { 0.83, 0 }, { 0.89, 1, ease = "in" }, { 0.95, 0, ease = "in" } },
		carry = { "left", 0.12, 0.7, "shell", 0.22, 0.09 }, -- comes with every reach and goes in: how often, and for how much of it it is gone
	},
	bolt = { -- the right hand works the bolt and presses the rounds in from above
		gun = {
			{ 0, REST },
			{ 0.1, turn(-0.04, 0.06, 0, 12, 10, 16) },
			{ 0.2, turn(-0.04, 0.05, 0.06, 15, 10, 16), ease = "in" },
			{ 0.8, turn(-0.04, 0.06, 0, 12, 10, 16) },
			{ 0.9, turn(-0.03, -0.05, 0, 8, 6, 8), ease = "in" },
			{ 1, REST },
		},
		right = {
			{ 0, v(0, 0, 0) },
			{ 0.08, v(0.14, 0.16, -0.27) },
			{ 0.13, v(0.16, 0.36, -0.27), ease = "in" },
			{ 0.2, v(0.16, 0.36, 0.06), ease = "in" },
			{ 0.3, v(0.34, -0.36, 0.3) },
			{ 0.4, v(0.04, 0.38, -0.12), ease = "out" },
			{ 0.44, v(0.04, 0.26, -0.12), ease = "in" },
			{ 0.52, v(0.34, -0.36, 0.3) },
			{ 0.62, v(0.04, 0.38, -0.12), ease = "out" },
			{ 0.67, v(0.04, 0.26, -0.12), ease = "in" },
			{ 0.76, v(0.16, 0.36, 0.06) },
			{ 0.84, v(0.16, 0.36, -0.27), ease = "in" },
			{ 0.9, v(0.14, 0.16, -0.27), ease = "in" },
			{ 1, v(0, 0, 0) },
		},
		open = { { 0.08, 0 }, { 0.13, 0.5, ease = "in" }, { 0.2, 1, ease = "in" }, { 0.76, 1 }, { 0.84, 0.5, ease = "in" }, { 0.9, 0, ease = "in" } },
		carry = { "right", 0.3, 0.67, "round", 0.22, 0.08 },
	},
	cylinder = { -- swung out, tipped back to empty it, filled from below, and flicked shut
		gun = {
			{ 0, REST },
			{ 0.1, turn(-0.06, 0.1, 0, 14, 10, 34) },
			{ 0.22, turn(-0.08, 0.14, 0.02, 62, 6, 26), ease = "out" },
			{ 0.32, turn(-0.08, 0.1, 0.02, 58, 6, 26) },
			{ 0.46, turn(-0.08, 0.12, -0.02, -14, 14, 38) },
			{ 0.76, turn(-0.08, 0.12, -0.02, -12, 14, 38) },
			{ 0.86, turn(0, 0.02, 0.02, 12, -6, -20), ease = "in" },
			{ 1, REST },
		},
		left = {
			{ 0, 0, v(0, 0, 0) },
			{ 0.12, 1, v(-0.08, 0.32, -0.1) },
			{ 0.3, 1, v(-0.08, 0.3, -0.1) },
			{ 0.42, 1, v(-0.26, -0.6, 0.35) },
			{ 0.58, 1, v(-0.06, 0.4, 0.2), ease = "out" },
			{ 0.66, 1, v(-0.06, 0.4, 0.06), ease = "in" },
			{ 0.76, 1, v(-0.12, 0.3, -0.05) },
			{ 1, 0, v(0, 0, 0) },
		},
		carry = { "left", 0.42, 0.66, "speedloader" },
		swung = { { 0.08, 0 }, { 0.15, 1, ease = "out" }, { 0.78, 1 }, { 0.84, 0, ease = "in" } },
	},
	tube = { -- muzzle down and across, the rocket goes in at the front
		gun = {
			{ 0, REST },
			{ 0.18, turn(0.1, -0.12, 0.3, 4, 52, 6) },
			{ 0.62, turn(0.1, -0.12, 0.3, 4, 52, 6) },
			{ 0.7, turn(0.13, -0.11, 0.38, 5, 51, 6), ease = "in" },
			{ 1, REST },
		},
		left = {
			{ 0, 0, v(0, 0, 0) },
			{ 0.2, 1, v(-0.5, -0.9, -0.1) },
			{ 0.3, 1, v(-0.5, -0.9, -0.1) },
			{ 0.52, 1, v(0, 0.24, -3.1), ease = "out" },
			{ 0.7, 1, v(0, 0.24, -1.7), ease = "in" },
			{ 1, 0, v(0, 0, 0) },
		},
		part = { "Rocket", 0.2, 0.7, v(0, 0.24, -1.7) },
	},
	nock = { -- over the shoulder for an arrow, and onto the string
		gun = {
			{ 0, REST },
			{ 0.3, turn(0.02, -0.06, 0.04, -4, -4, 10) },
			{ 0.7, turn(0.02, -0.04, 0.02, -3, -4, 10) },
			{ 1, REST },
		},
		right = {
			{ 0, v(0, 0, 0) },
			{ 0.34, v(0.62, 0.5, 0.7), ease = "out" },
			{ 0.44, v(0.62, 0.46, 0.7) },
			{ 0.78, v(0.02, 0, 0.06), ease = "out" },
			{ 1, v(0, 0, 0) },
		},
		carry = { "right", 0.4, 1, "arrow" },
	},
	cock = { -- the string comes back with one hand, then the bolt is laid in the groove
		gun = {
			{ 0, REST },
			{ 0.12, turn(-0.06, -0.1, 0.1, -16, 8, 6) },
			{ 0.4, turn(-0.06, -0.12, 0.02, -14, 8, 6), ease = "in" },
			{ 0.85, turn(-0.04, -0.05, 0.04, 6, 6, 8) },
			{ 1, REST },
		},
		left = {
			{ 0, 0, v(0, 0, 0) },
			{ 0.14, 1, v(0, 0.06, -0.5) },
			{ 0.4, 1, v(0, 0.06, 0.06), ease = "in" },
			{ 0.54, 1, v(-0.3, -0.7, 0.3) },
			{ 0.74, 1, v(0, 0.08, -0.16), ease = "out" },
			{ 0.84, 1, v(0, 0.02, -0.06), ease = "in" },
			{ 1, 0, v(0, 0, 0) },
		},
		carry = { "left", 0.54, 0.84, "bolt" },
		open = { { 0.14, 0 }, { 0.4, 1, ease = "in" } },
	},
}
-- After a shot, in seconds, because the gun's own rate decides when the next one may come.
local AFTER: { [string]: Work } = {
	mag = { open = { { 0, 0 }, { 0.03, 1, ease = "out" }, { 0.1, 0, ease = "in" } } }, -- the shot does it
	shells = {
		open = { { 0.2, 0 }, { 0.34, 1, ease = "in" }, { 0.5, 0, ease = "in" } },
		gun = { { 0.2, REST }, { 0.32, turn(-0.02, -0.03, 0.06, 4, 2, 5) }, { 0.5, turn(-0.02, -0.01, -0.02, 1, 1, 3), ease = "in" }, { 0.75, REST } },
		left = { { 0.2, 0, v(0, 0, 0) }, { 0.34, 0, v(0, 0, 0.31), ease = "in" }, { 0.5, 0, v(0, 0, 0), ease = "in" } },
	},
	bolt = {
		gun = { { 0.25, REST }, { 0.42, turn(-0.03, -0.05, 0.03, 5, 4, 9) }, { 0.6, turn(-0.03, -0.05, 0.08, 8, 4, 9), ease = "in" }, { 0.78, turn(-0.03, -0.04, 0, 4, 4, 7), ease = "in" }, { 1.05, REST } },
		right = { { 0.2, v(0, 0, 0) }, { 0.36, v(0.14, 0.16, -0.27) }, { 0.44, v(0.16, 0.36, -0.27), ease = "in" }, { 0.56, v(0.16, 0.36, 0.06), ease = "in" }, { 0.7, v(0.16, 0.36, -0.27), ease = "in" }, { 0.78, v(0.14, 0.16, -0.27), ease = "in" }, { 1, v(0, 0, 0) } },
		open = { { 0.36, 0 }, { 0.44, 0.5, ease = "in" }, { 0.56, 1, ease = "in" }, { 0.7, 0.5, ease = "in" }, { 0.78, 0, ease = "in" } },
	},
}

-- GESTURES: what is done with everything that is neither swung nor fired. The thing goes towards a place given twice, from the eye and on a body.
-- keys: { time, share of the way, from the eye, on a body }. at: when it takes effect. gone: it has left the hand from then on.
-- left: where the other hand is, from the eye.
type Gesture = { seconds: number, at: number, keys: { { any } }, gone: number?, left: { { any } }? }
local MOUTH, MOUTH_ON = turn(0.1, -0.46, -0.92, 26, 8, 4), turn(0.12, 0.95, -1.05, 26, 0, 0)
local function eating(): { { any } }
	local keys = { { 0, 0, MOUTH, MOUTH_ON }, { 0.22, 1, MOUTH, MOUTH_ON, ease = "out" } }
	for bite = 0, 2 do -- up to the mouth and away a little, three times
		local t = 0.22 + bite * 0.2
		table.insert(keys, { t + 0.08, 1, MOUTH * turn(0, 0.12, 0.14, 16), MOUTH_ON * turn(0, 0.08, 0.1, 14), ease = "in" })
		table.insert(keys, { t + 0.2, 1, MOUTH, MOUTH_ON, ease = "out" })
	end
	table.insert(keys, { 1, 0, MOUTH, MOUTH_ON })
	return keys
end
local DRINK, DRINK_ON = turn(0.04, -0.36, -0.86, 72, 4, 0), turn(0.08, 1.02, -1, 72, 0, 0)
local ARM, ARM_ON = turn(-0.02, -0.42, -1.3, 0, 10, 80), turn(-0.5, -0.1, -1.15, 0, 0, 80)
local function wrapping(): { { any } }
	local keys = { { 0, 0, ARM, ARM_ON } }
	for i = 0, 8 do -- round and round the forearm
		local a = i * math.pi * 2 / 3
		local round = CFrame.new(0.05 * i / 8, math.cos(a) * 0.17, math.sin(a) * 0.17)
		table.insert(keys, { 0.18 + i * 0.075, 1, round * ARM, round * ARM_ON })
	end
	table.insert(keys, { 1, 0, ARM, ARM_ON })
	return keys
end
local COVER = turn(0, 0, 0, 0, 180, 0) -- a magazine shows its cover
local READ, READ_ON = turn(0.04, -0.62, -1.05, 26, 4, 0) * COVER, turn(0.25, 0.45, -1.2, 24, 8, 0) * COVER
local BOOK = turn(-0.2, -0.6, -1.12, 26, 4, 0) * CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, -Vector3.zAxis, -Vector3.yAxis) -- the left palm under the other half
local WORK, WORK_ON = turn(0.24, -0.4, -1.75, -14, 8, 0), turn(0.6, 0.35, -1.7, -14, 0, 0)
local TAP, TAP_ON = turn(0.16, -0.34, -1.6, -58, 8, 4), turn(0.6, 0.45, -1.6, -58, 0, 0)
Moves.GESTURES = {
	throw = {
		seconds = 0.85,
		at = 0.42,
		gone = 0.42,
		keys = {
			{ 0, 0, REST, REST },
			{ 0.27, 1, turn(0.82, 0.02, -0.92, 44, -14, -16), turn(1.25, 1.25, 0.35, 50, 0, -10), ease = "out" },
			{ 0.42, 1, turn(0.2, 0.12, -1.75, -44, 8, 6), turn(0.75, 1.35, -1.5, -40, 0, 0), ease = "in" },
			{ 0.62, 1, turn(-0.3, -0.72, -1.5, -84, 20, 10), turn(0.2, -0.1, -1.3, -80, 0, 0), ease = "out" },
			{ 0.8, 1, turn(0.4, -1.7, -1.2, -30, 10, 0), turn(0.8, -0.7, -0.8, -30, 0, 0) },
			{ 1, 0, turn(0.4, -1.7, -1.2, -30, 10, 0), turn(0.8, -0.7, -0.8, -30, 0, 0) },
		},
	},
	eat = { seconds = 1.35, at = 0.8, keys = eating() },
	drink = {
		seconds = 1.4,
		at = 0.75,
		keys = {
			{ 0, 0, DRINK, DRINK_ON },
			{ 0.28, 1, DRINK * turn(0, 0, 0, -34), DRINK_ON * turn(0, 0, 0, -34), ease = "out" },
			{ 0.42, 1, DRINK, DRINK_ON },
			{ 0.56, 1, DRINK * turn(0, 0, 0, 8), DRINK_ON * turn(0, 0, 0, 8) },
			{ 0.66, 1, DRINK * turn(0, 0, 0, 2), DRINK_ON * turn(0, 0, 0, 2) },
			{ 0.76, 1, DRINK * turn(0, 0, 0, 14), DRINK_ON * turn(0, 0, 0, 14) },
			{ 1, 0, DRINK, DRINK_ON },
		},
	},
	wrap = {
		seconds = 1.6,
		at = 0.8,
		keys = wrapping(),
		left = { { 0, turn(-0.75, -1.5, -1) }, { 0.16, turn(-0.02, -0.46, -1.62, -10, -62, 0), ease = "out" }, { 0.84, turn(-0.02, -0.46, -1.62, -10, -62, 0) }, { 1, turn(-0.75, -1.5, -1) } },
	},
	read = {
		seconds = 1.7,
		at = 0.82,
		keys = {
			{ 0, 0, READ, READ_ON },
			{ 0.22, 1, READ, READ_ON, ease = "out" },
			{ 0.42, 1, READ * turn(-0.02, 0.01, 0, 3, -5), READ_ON * turn(0, 0.02, 0, 3, -5) },
			{ 0.62, 1, READ * turn(0.02, 0, 0, -2, 5), READ_ON * turn(0, 0, 0, -2, 5) },
			{ 0.8, 1, READ, READ_ON },
			{ 1, 0, READ, READ_ON },
		},
		left = { { 0, turn(-0.75, -1.5, -0.9) }, { 0.22, BOOK, ease = "out" }, { 0.8, BOOK }, { 1, turn(-0.75, -1.5, -0.9) } },
	},
	place = { -- put down in front
		seconds = 0.42,
		at = 0,
		keys = {
			{ 0, 0, REST, REST },
			{ 0.38, 1, turn(0.3, -0.62, -2, -22, 4, 0), turn(0.7, -0.3, -1.75, -24, 0, 0), ease = "in" },
			{ 0.5, 1, turn(0.3, -0.72, -1.96, -26, 4, 0), turn(0.7, -0.4, -1.7, -28, 0, 0) },
			{ 1, 0, turn(0.3, -0.62, -2, -22, 4, 0), turn(0.7, -0.3, -1.75, -24, 0, 0) },
		},
	},
	tap = { -- a hammer on a wall that is mended or made stronger
		seconds = 0.5,
		at = 0,
		keys = {
			{ 0, 0, TAP, TAP_ON },
			{ 0.22, 1, TAP * turn(0, 0.12, 0.16, 48), TAP_ON * turn(0, 0.12, 0.16, 48), ease = "out" },
			{ 0.42, 1, TAP, TAP_ON, ease = "in" },
			{ 0.58, 1, TAP * turn(0, 0.05, 0.08, 24), TAP_ON * turn(0, 0.05, 0.08, 24), ease = "out" },
			{ 0.72, 1, TAP, TAP_ON, ease = "in" },
			{ 1, 0, TAP, TAP_ON },
		},
	},
	work = { -- fiddled with: locks, wires, engines, seeds
		seconds = 0.8,
		at = 0,
		keys = {
			{ 0, 0, WORK, WORK_ON },
			{ 0.25, 1, WORK, WORK_ON, ease = "out" },
			{ 0.4, 1, WORK * turn(0, 0, -0.04, 0, 0, -20), WORK_ON * turn(0, 0, -0.04, 0, 0, -20) },
			{ 0.55, 1, WORK * turn(0.01, -0.01, 0, 0, 0, 16), WORK_ON * turn(0, 0, 0, 0, 0, 16) },
			{ 0.7, 1, WORK * turn(0, 0, -0.04, 0, 0, -20), WORK_ON * turn(0, 0, -0.04, 0, 0, -20) },
			{ 1, 0, WORK, WORK_ON },
		},
	},
} :: { [string]: Gesture }
-- Which of them using this item from the hand plays.
function Moves.using(item: any): string
	return if type(item.mag) == "string" then "read"
		elseif item.food and not (item.water and item.water > item.food) then "eat"
		elseif item.water or item.food then "drink"
		elseif item.health or item.cureLeg or item.cureBleed then "wrap"
		else "eat"
end

-- WHAT A MOMENT LOOKS LIKE -----------------------------------------------------------------------------------------------------------------
-- rise: 0 to 1 while it is taken out. aim, run: 0 to 1. swing: share done, with n and power. load: share of a reload done. since: seconds since
-- the last shot. empty: nothing left in it. kick: recoil left. gesture and at: one of the above and the share done. Anything left out is at rest.
export type Moment = { rise: number?, aim: number?, run: number?, swing: number?, n: number?, power: boolean?, load: number?, since: number?, kick: number?, gesture: string?, at: number?, ready: boolean?, empty: boolean? }
-- grip: where the item is, from the eye or the root. right and left: the palms, from the grip. carry: what is in which hand. parts: where the gun's own moving parts are, from their places and along the gun; false is not there at all. string: the middle of a bow string. chest: degrees the chest turns with it.
export type Look = { grip: CFrame, right: CFrame, left: CFrame?, gone: boolean, carry: { any }?, parts: { [string]: CFrame | false }, string: Vector3?, chest: number }

local AWAY = turn(0, -1.25, 0.28, -28, 0, 0)
local SPRINT_TOOL = turn(-0.14, -0.18, 0.06, -14, 18, 16)
local SPRINT_GUN = turn(-0.10, -0.14, 0.04, -12, 28, 10)
local DRAW = 0.62 -- how far a bow string comes back

local function value(keys: { { any } }?, t: number): number
	if not keys then
		return 0
	end
	local from, to, share = between(keys, t)
	return from[2] + (to[2] - from[2]) * share
end
local function about(pivot: Vector3, turned: CFrame): CFrame
	return CFrame.new(pivot) * turned * CFrame.new(-pivot)
end

-- The gun's own parts for one moment. item.travel: how far the action comes back. item.axis: a point on what turns about the barrel's direction,
-- a bolt or a cylinder. item.hinge: what a cylinder swings out on. item.cock: what a hammer turns on.
local function action(item: any, m: Moment, work: Work?, t: number): { [string]: CFrame | false }
	local parts: { [string]: CFrame | false } = {}
	local loading = m.load ~= nil and m.load >= 0 and m.load < 1
	local open = value(work and work.open, t)
	if item.locks and m.empty and not (loading and t > 0.9) then
		open = if m.since and m.since < 0.03 then open else 1 -- the last shot leaves it standing open
	end
	if item.travel then
		local back = CFrame.new(0, 0, item.travel * open)
		parts.Slide, parts.Pump = back, back
		parts.Bolt = if item.axis then CFrame.new(0, 0, item.travel * math.max(0, open * 2 - 1)) * about(item.axis, CFrame.Angles(0, 0, rad(62) * math.min(1, open * 2))) else back
	end
	if item.hinge then
		local out = about(item.hinge, CFrame.Angles(0, 0, rad(84) * value(work and work.swung, t)))
		local cocked = math.clamp(((m.since or 9) - 0.12) / 0.14, 0, 1)
		parts.Crane = out
		parts.Cylinder = out * about(item.axis, CFrame.Angles(0, 0, rad(60) * cocked)) -- one chamber on: six are alike, so nobody counts
		parts.Hammer = about(item.cock, CFrame.Angles(rad(34) * cocked, 0, 0))
	end
	if item.load == "tube" and m.empty then
		parts.Rocket = false
	end
	return parts
end

local function worked(item: any, m: Moment, left: CFrame?): (CFrame, CFrame, CFrame?, { any }?, { [string]: CFrame | false })
	local work: Work?, t = nil, 0
	if m.load and m.load >= 0 and m.load < 1 then
		work, t = LOADS[item.load or "mag"], m.load
	elseif m.since and AFTER[item.load or ""] then
		work, t = AFTER[item.load], m.since
	end
	local right, parts = item.hand :: CFrame, action(item, m, work, t)
	if not work then
		return REST, right, left, nil, parts
	end
	if work.left and left then
		local from, to, share = between(work.left, t)
		local far = from[2] + (to[2] - from[2]) * share
		local away = (from[3] :: Vector3):Lerp(to[3], share)
		local part = work.part
		if part and t >= part[2] then
			parts[part[1]] = if t < part[3] then CFrame.new(away - part[4]) else REST
		end
		left = CFrame.new(away) * left:Lerp(item.mag or left, far)
	end
	if work.right then
		local from, to, share = between(work.right, t)
		right = CFrame.new((from[2] :: Vector3):Lerp(to[2], share)) * right
	end
	local carry = work.carry
	if carry then
		local shown = t >= carry[2] and t < carry[3]
		if shown and carry[5] then
			shown = (t - carry[2]) % carry[5] < carry[5] - carry[6]
		end
		carry = if shown then { carry[1], carry[4] } else nil
	end
	return if work.gun then along(work.gun, t) else REST, right, left, carry, parts
end

local function drawn(item: any, m: Moment): number
	return if item.load == "nock" and m.ready then (m.aim or 0) * DRAW else 0
end
-- item.string: one end, the other end, the middle at rest, and the middle when a crossbow's nut has caught it.
local function stringAt(item: any, m: Moment, draw: number): Vector3?
	local s = item.string
	if not s then
		return nil
	elseif s[4] then
		local loading = m.load ~= nil and m.load >= 0 and m.load < 1
		return s[3]:Lerp(s[4], if loading then value(LOADS.cock.open, m.load :: number) elseif m.ready then 1 else 0)
	end
	return s[3] + v(0, 0, draw)
end

-- From the eye.
function Moves.view(item: any, m: Moment): Look
	local aim = m.aim or 0
	local rest = (item.hold :: CFrame):Lerp(item.aim or item.hold, aim) * REST:Lerp(if item.ammo then SPRINT_GUN else SPRINT_TOOL, m.run or 0)
	local act = if m.swing then Moves.swing(item, m.swing, m.n or 0, m.power) else REST
	local kick = (m.kick or 0) * (1 - 0.5 * aim) * (item.kick or 1)
	act *= CFrame.new(0, 0.018 * kick, 0.13 * kick) * CFrame.Angles(rad(6 * kick), 0, 0)
	local gun, right, left, carry, parts = worked(item, m, item.left)
	act *= gun
	local gone = false
	local g = m.gesture and Moves.GESTURES[m.gesture] :: Gesture?
	if g and m.at and m.at < 1 then
		local from, to, share = between(g.keys, m.at)
		local near, far = rest:Lerp(from[3], from[2]), rest:Lerp(to[3], to[2])
		rest = near:Lerp(far, share)
		gone = g.gone ~= nil and m.at >= g.gone
	end
	local grip = AWAY:Lerp(REST, m.rise or 1) * rest * act
	if g and m.at and m.at < 1 and g.left then
		left = grip:Inverse() * along(g.left, m.at)
	end
	local draw = drawn(item, m)
	return { grip = grip, right = CFrame.new(0, 0, draw) * right, left = left, gone = gone, carry = carry, parts = parts, string = stringAt(item, m, draw), chest = 0 }
end

-- A real arm is only so long. The item comes in until the hands get to it.
local ARM_LENGTH = 1.95
local function withinReach(at: CFrame, item: any, right: CFrame, left: CFrame?, twist: number): CFrame
	local chest, size = CFrame.Angles(0, -rad(twist), 0), item.size or 1
	for _, side in { 1, -1 } do
		local hand = if side == 1 then right else left
		if hand then
			local gap = chest * v(0.92 * side, 0.67, 0) - at * (hand.Position * size)
			if gap.Magnitude > ARM_LENGTH then
				at += gap.Unit * (gap.Magnitude - ARM_LENGTH)
			end
		end
	end
	return at
end

-- From the root part of a body somebody else is looking at.
local EYE = CFrame.new(0, 1.15, -0.2)
function Moves.body(item: any, m: Moment): Look
	local aim, run, size = m.aim or 0, m.run or 0, item.size or 1
	local rest = CFrame.new(0, -0.15 * run, 0.1 * run) * (item.body :: CFrame):Lerp(item.bodyAim or item.body, aim)
	rest *= REST:Lerp(CFrame.Angles(rad(if item.ammo then -14 else 10), 0, 0), run)
	local gone = false
	local g = m.gesture and Moves.GESTURES[m.gesture] :: Gesture?
	if g and m.at and m.at < 1 then
		local from, to, share = between(g.keys, m.at)
		rest = rest:Lerp(from[4], from[2]):Lerp(rest:Lerp(to[4], to[2]), share)
		gone = g.gone ~= nil and m.at >= g.gone
	end
	rest *= CFrame.new(-(item.hand :: CFrame).Position * size)
	local act = if m.swing then Moves.swing(item, m.swing, m.n or 0, m.power) else REST
	local kick = (m.kick or 0) * (item.kick or 1)
	act *= CFrame.new(0, 0.03 * kick, 0.2 * kick) * CFrame.Angles(rad(9 * kick), 0, 0)
	local chest = math.clamp(act.X * 42, -26, 26) -- the shoulders go with a swing
	local gun, right, left, carry, parts = worked(item, m, item.leftBody or item.left)
	act *= gun
	local draw = drawn(item, m)
	right = CFrame.new(0, 0, draw) * right
	local twist = (item.twist or 0) + chest
	local busy = m.load ~= nil and m.load < 1 -- a hand that is off fetching a magazine does not drag the gun along
	local grip = withinReach(EYE * AWAY:Lerp(REST, m.rise or 1) * EYE:Inverse() * rest * act, item, item.hand, if busy then nil else left, twist)
	return { grip = grip, right = right, left = left, gone = gone, carry = carry, parts = parts, string = stringAt(item, m, draw), chest = chest }
end

return Moves

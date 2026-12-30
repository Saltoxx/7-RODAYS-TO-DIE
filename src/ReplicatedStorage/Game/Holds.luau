--!strict
-- How each thing is held. Every grip and pose is here and nowhere else.
-- hand and left: where the right and the left palm sit on the model, whose own origin is its grip (+Y up the shaft or -Z down the barrel).
-- hold and aim: where the model sits from the eye, in first person.
-- body and bodyAim: where the right palm is from the root part, as everyone else sees it. twist: how far the chest turns away, so the far hand reaches.
-- mag: where the left palm goes in the middle of a reload.
-- size: how big it is on a body. bulk: how much thicker than that, so a thin gun still shows between blocky hands. Looks only: hits and range never read them.
-- style: which swing in Moves. load: which reload in Moves, and what is worked after a shot. kick: how hard it recoils, 1 if not named.
-- travel: how far a slide, bolt or pump comes back. locks: it stays back on an empty magazine. eject: where the empty case comes out.
-- axis: a point on the line a turning bolt or a cylinder turns about. hinge: what a cylinder swings out on. cock: what the hammer turns on.
-- string: of a bow: one end, the other, its middle at rest, and its middle when a crossbow has caught it.
-- thick: half the width and half the depth of the handle in the right hand, then in the left, then half the width of what lies on an open palm.
-- leftBody: where the left palm sits on a body, where the first-person place is too far down the barrel.
local rad = math.rad
local function pose(x: number, y: number, z: number, pitch: number?, yaw: number?, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(rad(pitch or 0), rad(yaw or 0), rad(roll or 0))
end
local UNDER = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, -Vector3.zAxis, -Vector3.yAxis) -- palm up under a barrel or a loose thing

export type Hold = { hold: CFrame, aim: CFrame?, hand: CFrame, left: CFrame?, body: CFrame?, bodyAim: CFrame?, twist: number?, size: number?, bulk: number?, leftBody: CFrame?, thick: { number }?, mag: CFrame?, style: string?, load: string?, kick: number?, travel: number?, locks: boolean?, eject: Vector3?, axis: Vector3?, hinge: Vector3?, cock: Vector3?, string: { Vector3 }? }
local HOLDS: { [string]: Hold } = {
	loose = { -- food, ammunition and things to throw: everything not named below
		hold = pose(0.56, -0.56, -1.5, 4, 10, -4),
		hand = CFrame.new(0, -0.02, 0) * UNDER,
		body = pose(0.95, -0.1, -1.25, 0, 10, 0),
	},
	carried = { -- building pieces, machines and heavy cans, on both hands
		hold = pose(0.3, -0.78, -1.75, 4, 8, 0),
		hand = CFrame.new(0.24, -0.02, 0) * UNDER,
		left = CFrame.new(-0.24, -0.02, 0) * UNDER,
		body = pose(0.4, -0.3, -1.3, 0, 0, 0),
	},
	stoneaxe = {
		style = "overhead",
		hold = pose(0.68, -0.72, -1.52, -14, 24, 12),
		hand = CFrame.new(0, -0.1, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	woodclub = {
		style = "swipe",
		hold = pose(0.76, -0.68, -1.6, -16, 18, 12),
		hand = CFrame.new(0, -0.08, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	club = {
		style = "swipe",
		hold = pose(0.3, -0.86, -1.85, -14, -8, -26),
		hand = CFrame.new(0, 0.28, 0),
		left = pose(0, -0.22, 0, 0, -24, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	axe = {
		style = "overhead",
		hold = pose(0.26, -1.06, -1.95, -14, 20, -26),
		hand = CFrame.new(0, 0.48, 0),
		left = pose(0, -0.38, 0, 0, -26, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	sledge = {
		style = "overhead",
		hold = pose(0.28, -0.92, -1.85, -14, 20, -26),
		hand = CFrame.new(0, 0.36, 0),
		left = pose(0, -0.52, 0, 0, -26, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	shovel = {
		style = "dig",
		hold = pose(0.7, -1.0, -1.45, -72, 12, 4),
		hand = pose(0, -0.75, 0, 0, 70, 0),
		left = pose(0, 0.55, 0, 0, -150, 0),
		body = pose(0.95, -0.45, -0.45, -70, 15, 0),
		twist = 30,
	},
	pickaxe = {
		style = "overhead",
		hold = pose(0.42, -1.15, -2.05, -14, 20, -26),
		hand = CFrame.new(0, 0.4, 0),
		left = pose(0, -0.45, 0, 0, -26, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	auger = {
		style = "drill",
		hold = pose(0.74, -1.0, -1.85, 10, 20, 0),
		hand = CFrame.new(0, 0.1, 0.48),
		left = pose(-0.34, 0.1, -0.62, 0, 0, 90),
		body = pose(0.6, -0.3, -1.05, -16, 8, 0),
		twist = 30,
	},
	hammer = {
		style = "overhead",
		hold = pose(0.62, -0.44, -1.26, -12, 28, 12),
		hand = CFrame.new(0, -0.32, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	wrench = {
		style = "swipe",
		hold = pose(0.62, -0.44, -1.22, -12, 34, 12),
		hand = CFrame.new(0, -0.28, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	crowbar = {
		style = "swipe",
		hold = pose(0.68, -0.4, -1.5, -14, 28, 12),
		hand = CFrame.new(0, -0.58, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	knife = {
		style = "knife",
		hold = pose(0.56, -0.42, -1.16, -24, 34, 18),
		hand = CFrame.new(0, -0.08, 0),
		body = pose(1.15, -0.15, -1.2, -60, 10, 0),
	},
	machete = {
		style = "slash",
		hold = pose(0.66, -0.56, -1.44, -16, 36, 14),
		hand = CFrame.new(0, -0.06, 0),
		body = pose(1.2, -0.25, -1.1, -45, 8, -4),
	},
	spear = {
		style = "lunge",
		hold = pose(0.76, -0.54, -1.36, -60, 14, 6),
		hand = pose(0, -0.28, 0, 0, 70, 0),
		left = pose(0, 0.72, 0, 0, -150, 0),
		body = pose(0.95, -0.45, -0.35, -75, 15, 0),
		twist = 30,
	},
	torch = {
		style = "swipe",
		hold = pose(0.72, -0.62, -1.44, -10, 14, -6),
		hand = CFrame.new(0, -0.18, 0),
		body = pose(1.15, 0.05, -1.2, -15, 0, -6),
	},
	lantern = {
		hold = pose(0.25, -0.1, -2.3, 0, -18, 0),
		hand = CFrame.new(-0.04, -0.02, 0.02) * CFrame.Angles(rad(-72), 0, 0),
		body = pose(1.1, 0.1, -1.2, 0, 0, 0),
	},
	pistol = {
		load = "mag",
		travel = 0.153,
		locks = true,
		eject = Vector3.new(0.06, 0.34, -0.2),
		hold = pose(0.3, -0.42, -1.4, 2, 5, 0),
		aim = pose(0, -0.385, -0.86),
		hand = CFrame.new(0.01, -0.08, 0.04),
		left = pose(-0.01, -0.15, 0.03, 0, -14, 6),
		body = pose(0.45, 0.1, -1.4, -15, 4, 0),
		bodyAim = pose(0.25, 0.6, -1.5),
		twist = 10,
		mag = pose(-0.04, -0.42, 0.05) * UNDER,
		size = 1.5,
		bulk = 1.3,
		thick = { 0.045, 0.085, 0.12, 0.15 },
	},
	rifle = {
		thick = { 0.07, 0.09 },
		load = "bolt",
		travel = 0.327,
		axis = Vector3.new(0, 0.185, 0),
		eject = Vector3.new(0.06, 0.2, -0.56),
		kick = 1.5,
		hold = pose(0.36, -0.5, -0.95, 1, 3, 0),
		aim = pose(0, -0.37, -0.52),
		hand = CFrame.new(0.02, -0.1, 0.06),
		left = pose(0, -0.1, -1.3, 0, -6, 0) * UNDER,
		body = pose(0.6, -0.1, -1.05, -22, 8, 0),
		bodyAim = pose(0.6, 0.5, -1.15),
		twist = 35,
		size = 1.1,
		bulk = 1.7,
		leftBody = pose(-0.02, -0.06, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.05, -0.12, -0.3) * UNDER,
	},
	ar = {
		load = "mag",
		travel = 0.2,
		locks = true,
		eject = Vector3.new(0.06, 0.32, -0.33),
		kick = 0.8,
		hold = pose(0.36, -0.56, -0.95, 1, 3, 0),
		aim = pose(0, -0.512, -0.5),
		hand = CFrame.new(0.02, -0.12, 0.05),
		left = pose(0, -0.18, -1.32, 0, -14, 0),
		body = pose(0.6, -0.1, -1.05, -22, 8, 0),
		bodyAim = pose(0.6, 0.5, -1.15),
		twist = 35,
		size = 1.2,
		bulk = 1.5,
		leftBody = pose(0, -0.08, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.02, -0.38, -0.62) * UNDER,
	},
	shotgun = {
		thick = { 0.07, 0.09 },
		load = "shells",
		travel = 0.31,
		eject = Vector3.new(0.07, 0.2, -0.68),
		kick = 1.6,
		hold = pose(0.36, -0.46, -0.95, 2, 4, 0),
		aim = pose(0, -0.325, -0.5),
		hand = CFrame.new(0.02, -0.17, 0.06) * CFrame.Angles(rad(10), 0, 0),
		left = pose(0, 0, -1.66, 0, -6, 0) * UNDER,
		body = pose(0.6, -0.1, -1.05, -22, 8, 0),
		bodyAim = pose(0.6, 0.5, -1.15),
		twist = 35,
		size = 1.15,
		bulk = 1.6,
		leftBody = pose(-0.02, -0.1, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.03, -0.14, -0.45) * UNDER,
	},
	bow = {
		load = "nock",
		string = { Vector3.new(0.012, -1.715, 0.489), Vector3.new(-0.019, 1.732, 0.476), Vector3.new(0, 0, 0.483) },
		hold = pose(-0.2, -0.5, -1.75, 0, 42, -20),
		aim = pose(-0.12, -0.52, -2, 0, 30, -8),
		hand = CFrame.new(0, 0, 0.64), -- on the string
		left = CFrame.identity,
		body = pose(0.15, 0.1, -0.85, -8, 0, -15),
		bodyAim = pose(0.15, 0.55, -0.75, 0, 0, -8),
		twist = 45,
	},
	crossbow = {
		thick = { 0.07, 0.09 },
		load = "cock",
		string = { Vector3.new(0.838, 0.078, -0.816), Vector3.new(-0.838, 0.092, -0.816), Vector3.new(0, 0.155, -0.816), Vector3.new(0, 0.16, -0.272) },
		hold = pose(0.4, -0.5, -1.2, 2, 5, 0),
		aim = pose(0, -0.32, -0.96),
		hand = CFrame.new(0.02, -0.06, 0.24),
		left = pose(-0.02, -0.04, -0.52, 0, -14, 0) * UNDER,
		body = pose(0.6, -0.1, -1.05, -20, 6, 0),
		bodyAim = pose(0.55, 0.5, -1.1),
		twist = 30,
		mag = pose(-0.05, 0.14, -0.3) * UNDER,
	},
	wiretool = {
		hold = pose(0.62, -0.44, -1.22, -12, 34, 12),
		hand = CFrame.new(0, -0.28, 0),
		body = pose(1.2, -0.2, -1.1, -25, 50, -4),
		size = 1.6,
	},
	chainsaw = {
		style = "drill",
		hold = pose(0.74, -1.0, -1.85, 10, 20, 0),
		hand = CFrame.new(0, 0.1, 0.48),
		left = pose(-0.34, 0.1, -0.62, 0, 0, 90),
		body = pose(0.6, -0.3, -1.05, -16, 8, 0),
		twist = 30,
	},
	magnum = {
		load = "cylinder",
		axis = Vector3.new(0, 0.227, 0),
		hinge = Vector3.new(-0.036, 0.135, 0),
		cock = Vector3.new(0, 0.252, 0.072),
		kick = 2,
		hold = pose(0.3, -0.43, -1.42, 2, 5, 0),
		aim = pose(0, -0.385, -0.9),
		hand = CFrame.new(0.01, -0.08, 0.04),
		left = pose(-0.01, -0.15, 0.03, 0, -14, 6),
		body = pose(0.45, 0.1, -1.4, -15, 4, 0),
		bodyAim = pose(0.25, 0.6, -1.5),
		twist = 10,
		mag = pose(-0.04, -0.42, 0.05) * UNDER,
		size = 1.6,
		bulk = 1.35,
		thick = { 0.045, 0.085, 0.12, 0.15 },
	},
	smg5 = {
		load = "mag",
		travel = 0.163,
		eject = Vector3.new(0.07, 0.3, -0.3),
		kick = 0.55,
		hold = pose(0.34, -0.52, -0.95, 1, 3, 0),
		aim = pose(0, -0.461, -0.5),
		hand = CFrame.new(0.02, -0.12, 0.05),
		left = pose(0, -0.16, -1.08, 0, -14, 0),
		body = pose(0.55, -0.08, -1.05, -20, 8, 0),
		bodyAim = pose(0.55, 0.5, -1.15),
		twist = 30,
		size = 1.05,
		bulk = 1.45,
		leftBody = pose(0, -0.08, -0.82, 0, -14, 0) * UNDER,
		mag = pose(-0.02, -0.36, -0.62) * UNDER,
	},
	rocketlauncher = {
		load = "tube",
		kick = 1.9,
		hold = pose(0.5, -0.56, -1.2, 2, 4, 0),
		aim = pose(0.23, -0.49, -0.84), -- its sight is on the left of the tube
		hand = CFrame.new(0.02, -0.17, 0.06) * CFrame.Angles(rad(10), 0, 0),
		left = pose(0, -0.1, -1.05, 0, -6, 0) * UNDER,
		body = pose(0.62, 0.08, -1.0, -12, 8, 0),
		bodyAim = pose(0.6, 0.52, -1.1),
		twist = 35,
		size = 1.35,
		bulk = 1.8,
		leftBody = pose(-0.02, -0.1, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.03, -0.14, -0.45) * UNDER,
	},
}
-- The same hold with the thing itself turned round in the hands.
local function turned(from: Hold, degrees: number): Hold
	local turn = CFrame.Angles(0, math.rad(degrees), 0)
	return {
		hold = from.hold * turn,
		hand = turn:Inverse() * from.hand,
		left = if from.left then turn:Inverse() * from.left else nil,
		body = if from.body then from.body * turn else nil,
	}
end
HOLDS.magazine = turned(HOLDS.loose, 180) -- the cover, not the back
HOLDS.clothes = turned(HOLDS.loose, 180)
HOLDS.vest = turned(HOLDS.carried, 180)
HOLDS.ride = turned(HOLDS.carried, 78) -- from the side
return HOLDS

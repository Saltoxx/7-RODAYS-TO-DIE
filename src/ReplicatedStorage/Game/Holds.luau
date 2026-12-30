--!strict
-- How each thing is held. Every grip and pose is here and nowhere else.
-- hand and left: where the right and the left palm sit on the model, whose own origin is its grip (+Y up the shaft or -Z down the barrel).
-- hold and aim: where the model sits from the eye, in first person.
-- body and bodyAim: where the right palm is from the root part, as everyone else sees it. twist: how far the chest turns away, so the far hand reaches.
-- mag: where the left palm goes in the middle of a reload.
-- size: how big it is on a body. bulk: how much thicker than that, so a thin gun still shows between blocky hands. Looks only: hits and range never read them.
-- leftBody: where the left palm sits on a body, where the first-person place is too far down the barrel.
local rad = math.rad
local function pose(x: number, y: number, z: number, pitch: number?, yaw: number?, roll: number?): CFrame
	return CFrame.new(x, y, z) * CFrame.fromOrientation(rad(pitch or 0), rad(yaw or 0), rad(roll or 0))
end
local UNDER = CFrame.fromMatrix(Vector3.zero, -Vector3.xAxis, -Vector3.zAxis, -Vector3.yAxis) -- palm up under a barrel or a loose thing

export type Hold = { hold: CFrame, aim: CFrame?, hand: CFrame, left: CFrame?, body: CFrame?, bodyAim: CFrame?, twist: number?, size: number?, bulk: number?, leftBody: CFrame?, mag: CFrame? }
local HOLDS: { [string]: Hold } = {
	loose = { -- food, blocks and things to throw: everything not named below
		hold = pose(0.65, -0.7, -1.5, 0, 10, 0),
		hand = CFrame.new(0, -0.1, 0) * UNDER,
		body = pose(0.95, -0.2, -1.25, 0, 10, 0),
	},
	stoneaxe = {
		hold = pose(0.68, -0.72, -1.52, -14, 24, 12),
		hand = CFrame.new(0, -0.1, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	woodclub = {
		hold = pose(0.76, -0.68, -1.6, -16, 18, 12),
		hand = CFrame.new(0, -0.08, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	club = {
		hold = pose(0.3, -0.86, -1.85, -14, -8, -26),
		hand = CFrame.new(0, 0.28, 0),
		left = pose(0, -0.22, 0, 0, -24, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	axe = {
		hold = pose(0.26, -1.06, -1.95, -14, 20, -26),
		hand = CFrame.new(0, 0.48, 0),
		left = pose(0, -0.38, 0, 0, -26, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	sledge = {
		hold = pose(0.28, -0.92, -1.85, -14, 20, -26),
		hand = CFrame.new(0, 0.36, 0),
		left = pose(0, -0.52, 0, 0, -26, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	shovel = {
		hold = pose(0.7, -1.0, -1.45, -72, 12, 4),
		hand = pose(0, -0.75, 0, 0, 70, 0),
		left = pose(0, 0.55, 0, 0, -150, 0),
		body = pose(0.95, -0.45, -0.45, -70, 15, 0),
		twist = 30,
	},
	pickaxe = {
		hold = pose(0.42, -1.15, -2.05, -14, 20, -26),
		hand = CFrame.new(0, 0.4, 0),
		left = pose(0, -0.45, 0, 0, -26, 0),
		body = pose(0.6, -0.1, -1.15, -20, 0, -40),
		twist = 15,
	},
	auger = {
		hold = pose(0.74, -1.0, -1.85, 10, 20, 0),
		hand = CFrame.new(0, 0.1, 0.48),
		left = pose(-0.34, 0.1, -0.62, 0, 0, 90),
		body = pose(0.6, -0.3, -1.05, -16, 8, 0),
		twist = 30,
	},
	hammer = {
		hold = pose(0.62, -0.44, -1.26, -12, 28, 12),
		hand = CFrame.new(0, -0.32, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	wrench = {
		hold = pose(0.62, -0.44, -1.22, -12, 34, 12),
		hand = CFrame.new(0, -0.28, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	crowbar = {
		hold = pose(0.68, -0.4, -1.5, -14, 28, 12),
		hand = CFrame.new(0, -0.58, 0),
		body = pose(1.2, -0.2, -1.1, -35, 8, -4),
	},
	knife = {
		hold = pose(0.56, -0.42, -1.16, -24, 34, 18),
		hand = CFrame.new(0, -0.08, 0),
		body = pose(1.15, -0.15, -1.2, -60, 10, 0),
	},
	machete = {
		hold = pose(0.66, -0.56, -1.44, -16, 36, 14),
		hand = CFrame.new(0, -0.06, 0),
		body = pose(1.2, -0.25, -1.1, -45, 8, -4),
	},
	spear = {
		hold = pose(0.76, -0.54, -1.36, -60, 14, 6),
		hand = pose(0, -0.28, 0, 0, 70, 0),
		left = pose(0, 0.72, 0, 0, -150, 0),
		body = pose(0.95, -0.45, -0.35, -75, 15, 0),
		twist = 30,
	},
	torch = {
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
		hold = pose(0.36, -0.34, -1.26, 2, 6, 0),
		aim = pose(0, -0.38, -1.14),
		hand = CFrame.new(0.01, -0.08, 0.04),
		left = pose(-0.06, -0.18, 0.08, 0, -24, 10),
		body = pose(0.45, 0.1, -1.4, -15, 4, 0),
		bodyAim = pose(0.25, 0.6, -1.5),
		twist = 10,
		mag = pose(-0.04, -0.42, 0.05) * UNDER,
		size = 1.5,
		bulk = 1.3,
	},
	rifle = {
		hold = pose(0.46, -0.52, -1.12, 1, 3, 0),
		aim = pose(0, -0.38, -0.82),
		hand = CFrame.new(0.02, -0.1, 0.06),
		left = pose(-0.02, -0.06, -1.3, 0, -14, 0) * UNDER,
		body = pose(0.6, -0.1, -1.05, -22, 8, 0),
		bodyAim = pose(0.6, 0.5, -1.15),
		twist = 35,
		size = 1.1,
		bulk = 1.7,
		leftBody = pose(-0.02, -0.06, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.05, -0.12, -0.3) * UNDER,
	},
	ar = {
		hold = pose(0.46, -0.56, -1.1, 1, 3, 0),
		aim = pose(0, -0.5, -0.86),
		hand = CFrame.new(0.02, -0.12, 0.05),
		left = pose(0, -0.18, -1.32, 0, -14, 0),
		body = pose(0.6, -0.1, -1.05, -22, 8, 0),
		bodyAim = pose(0.6, 0.5, -1.15),
		twist = 35,
		size = 1.2,
		bulk = 1.5,
		leftBody = pose(0, -0.08, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.02, -0.4, -0.4) * UNDER,
	},
	shotgun = {
		hold = pose(0.46, -0.48, -1.12, 2, 4, 0),
		aim = pose(0, -0.28, -0.84),
		hand = CFrame.new(0.02, -0.17, 0.06) * CFrame.Angles(rad(10), 0, 0),
		left = pose(-0.02, -0.1, -1.4, 0, -14, 0) * UNDER,
		body = pose(0.6, -0.1, -1.05, -22, 8, 0),
		bodyAim = pose(0.6, 0.5, -1.15),
		twist = 35,
		size = 1.15,
		bulk = 1.6,
		leftBody = pose(-0.02, -0.1, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.03, -0.14, -0.45) * UNDER,
	},
	bow = {
		hold = pose(-0.2, -0.5, -1.75, 0, 42, -20),
		aim = pose(-0.12, -0.52, -2, 0, 30, -8),
		hand = CFrame.new(0, 0, 0.64), -- on the string
		left = CFrame.identity,
		body = pose(0.15, 0.1, -0.85, -8, 0, -15),
		bodyAim = pose(0.15, 0.55, -0.75, 0, 0, -8),
		twist = 45,
	},
	crossbow = {
		hold = pose(0.42, -0.46, -1.06, 2, 5, 0),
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
		hold = pose(0.74, -1.0, -1.85, 10, 20, 0),
		hand = CFrame.new(0, 0.1, 0.48),
		left = pose(-0.34, 0.1, -0.62, 0, 0, 90),
		body = pose(0.6, -0.3, -1.05, -16, 8, 0),
		twist = 30,
	},
	magnum = {
		hold = pose(0.36, -0.34, -1.26, 2, 6, 0),
		aim = pose(0, -0.38, -1.14),
		hand = CFrame.new(0.01, -0.08, 0.04),
		left = pose(-0.06, -0.18, 0.08, 0, -24, 10),
		body = pose(0.45, 0.1, -1.4, -15, 4, 0),
		bodyAim = pose(0.25, 0.6, -1.5),
		twist = 10,
		mag = pose(-0.04, -0.42, 0.05) * UNDER,
		size = 1.6,
		bulk = 1.35,
	},
	smg5 = {
		hold = pose(0.44, -0.52, -1.08, 1, 3, 0),
		aim = pose(0, -0.46, -0.84),
		hand = CFrame.new(0.02, -0.12, 0.05),
		left = pose(0, -0.16, -1.08, 0, -14, 0),
		body = pose(0.55, -0.08, -1.05, -20, 8, 0),
		bodyAim = pose(0.55, 0.5, -1.15),
		twist = 30,
		size = 1.05,
		bulk = 1.45,
		leftBody = pose(0, -0.08, -0.82, 0, -14, 0) * UNDER,
		mag = pose(-0.02, -0.36, -0.35) * UNDER,
	},
	rocketlauncher = {
		hold = pose(0.48, -0.36, -1.04, 2, 4, 0),
		aim = pose(0.23, -0.49, -0.84), -- its sight is on the left of the tube
		hand = CFrame.new(0.02, -0.17, 0.06) * CFrame.Angles(rad(10), 0, 0),
		left = pose(-0.02, -0.1, -1.35, 0, -14, 0) * UNDER,
		body = pose(0.62, 0.08, -1.0, -12, 8, 0),
		bodyAim = pose(0.6, 0.52, -1.1),
		twist = 35,
		size = 1.35,
		bulk = 1.8,
		leftBody = pose(-0.02, -0.1, -0.95, 0, -14, 0) * UNDER,
		mag = pose(-0.03, -0.14, -0.45) * UNDER,
	},
}
return HOLDS

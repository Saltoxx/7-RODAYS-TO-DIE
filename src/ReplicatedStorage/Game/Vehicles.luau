--!strict
-- Shared drivable vehicle definitions: Bicycle, Minibike, Motorcycle, and Pickup Truck.
local Vehicles = {}

export type Spec = {
	id: string,
	name: string,
	maxSpeed: number,
	reverseSpeed: number,
	turnRate: number,
	accel: number,
	fuelMax: number, -- 0 = human powered (Bicycle uses stamina)
	fuelBurn: number, -- fuel/sec at full throttle
	trunkSlots: number,
	seats: number,
	maxHp: number,
	flying: boolean?,
	rideHeight: number, -- from the ground to the middle of the chassis with the wheels just touching
	size: Vector3,
	color: Color3,
	accent: Color3,
}

local rgb = Color3.fromRGB

Vehicles.ORDER = { "bicycle", "minibike", "motorcycle", "truck", "gyrocopter" }

Vehicles.SPECS = {
	bicycle = {
		id = "bicycle",
		name = "Bicycle",
		maxSpeed = 34,
		reverseSpeed = 10,
		turnRate = 2.3,
		accel = 28,
		fuelMax = 0,
		fuelBurn = 0,
		trunkSlots = 9,
		seats = 1,
		maxHp = 220,
		rideHeight = 1.65,
		size = Vector3.new(2.0, 2.8, 5.8),
		color = rgb(94, 118, 86),
		accent = rgb(52, 54, 56),
	},
	minibike = {
		id = "minibike",
		name = "Minibike",
		maxSpeed = 48,
		reverseSpeed = 12,
		turnRate = 2.4,
		accel = 38,
		fuelMax = 100,
		fuelBurn = 0.65,
		trunkSlots = 15,
		seats = 1,
		maxHp = 450,
		rideHeight = 1.45,
		size = Vector3.new(2.4, 2.8, 6.2),
		color = rgb(198, 108, 42),
		accent = rgb(44, 44, 46),
	},
	motorcycle = {
		id = "motorcycle",
		name = "Motorcycle",
		maxSpeed = 68,
		reverseSpeed = 14,
		turnRate = 2.1,
		accel = 54,
		fuelMax = 140,
		fuelBurn = 0.95,
		trunkSlots = 18,
		seats = 1,
		maxHp = 750,
		rideHeight = 1.7,
		size = Vector3.new(2.8, 3.2, 7.6),
		color = rgb(42, 44, 48),
		accent = rgb(186, 46, 38),
	},
	truck = {
		id = "truck",
		name = "Pickup Truck",
		maxSpeed = 58,
		reverseSpeed = 18,
		turnRate = 1.55,
		accel = 42,
		fuelMax = 240,
		fuelBurn = 1.35,
		trunkSlots = 21,
		seats = 2,
		maxHp = 1600,
		rideHeight = 2.1,
		size = Vector3.new(7.4, 5.2, 18.4),
		color = rgb(88, 94, 78),
		accent = rgb(134, 82, 48),
	},
	gyrocopter = {
		id = "gyrocopter",
		name = "Gyrocopter",
		maxSpeed = 96,
		reverseSpeed = 22,
		turnRate = 1.9,
		accel = 48,
		fuelMax = 280,
		fuelBurn = 1.55,
		trunkSlots = 18,
		seats = 2,
		maxHp = 950,
		flying = true,
		rideHeight = 2.5,
		size = Vector3.new(6.8, 5.4, 13.5),
		color = rgb(212, 168, 48),
		accent = rgb(44, 46, 52),
	},
} :: { [string]: Spec }

-- The models of each vehicle, made in blender/models/drive_*.py. Places are studs from the ground under the middle: X right, Y up, Z back.
export type Joint = {
	model: string,
	at: Vector3,
	tilt: number?, -- a steering wheel: how far its face leans back, in degrees
	lean: number?, -- a fork: how far it leans back; `at` is a point on its axis
	hub: boolean?, -- a wheel
	steers: number?, -- how far it turns at full lock, in radians
	fork: number?, -- a wheel that turns with this joint's fork
}
-- grip: the right handlebar grip. feet: the left and the right peg or pedal.
-- spins: rotors, turned by the server through the motor of that name.
export type Rig = { body: { string }, glass: string?, spins: { { model: string, at: Vector3, motor: string } }?, joints: { Joint }, radius: number, seats: { Vector3 }, lamps: { Lamp }, grip: Vector3?, feet: { Vector3 }? }
type Lamp = { number } -- x, y, z, radius

local v = Vector3.new
local function twoWheeler(name: string, radius: number, front: number, back: number, head: Vector3, lean: number, seat: Vector3, lamp: Lamp, grip: Vector3, feet: { Vector3 }): Rig
	return {
		body = { name .. "Body" },
		joints = {
			{ model = name .. "Fork", at = head, lean = lean, steers = 0.5 },
			{ model = name .. "Wheel", at = v(0, radius, front), hub = true, fork = 1 },
			{ model = name .. "Wheel", at = v(0, radius, back), hub = true },
		},
		radius = radius,
		seats = { seat },
		lamps = { lamp },
		grip = grip,
		feet = feet,
	}
end
Vehicles.RIGS = {
	truck = {
		body = { "TruckBody", "TruckCab" },
		glass = "TruckGlass",
		joints = {
			{ model = "TruckWheel", at = v(-2.72, 1.55, -5.2), hub = true, steers = 0.45 },
			{ model = "TruckWheel", at = v(2.72, 1.55, -5.2), hub = true, steers = 0.45 },
			{ model = "TruckWheel", at = v(-2.72, 1.55, 4.9), hub = true },
			{ model = "TruckWheel", at = v(2.72, 1.55, 4.9), hub = true },
			{ model = "TruckSteering", at = v(-1.45, 4.7, -0.84), tilt = 64, steers = 1.6 },
		},
		radius = 1.55,
		seats = { v(-1.45, 2.6, 0.5), v(1.45, 2.6, 0.5) },
		lamps = { { -2.6, 2.88, -8.16, 0.42 }, { 2.6, 2.88, -8.16, 0.42 }, { -1.8, 8.18, -2.05, 0.24 }, { -0.6, 8.18, -2.05, 0.24 }, { 0.6, 8.18, -2.05, 0.24 }, { 1.8, 8.18, -2.05, 0.24 } },
	},
	motorcycle = twoWheeler("Motorcycle", 1.18, -2.85, 2.75, v(0, 3.2, -1.72), 24.4, v(0, 2.88, 0.9), { 0, 2.92, -2.68, 0.33 }, v(1.22, 4.19, -0.98), { v(-0.82, 1.06, 0.6), v(0.82, 1.06, 0.6) }),
	minibike = twoWheeler("Minibike", 0.86, -2.15, 1.95, v(0, 2.62, -1.44), 22, v(0, 2.0, 0.5), { 0, 2.42, -1.93, 0.24 }, v(0.96, 3.68, -0.89), { v(-0.8, 0.71, 0.1), v(0.8, 0.71, 0.1) }),
	bicycle = twoWheeler("Bicycle", 1.2, -2.05, 1.85, v(0, 2.78, -1.36), 21, v(0, 3.3, 0.8), { 0, 2.62, -2.06, 0.14 }, v(1, 3.68, -0.57), { v(-0.5, 1.34, -0.38), v(0.5, 0.98, 0.62) }),
	gyrocopter = {
		body = { "GyrocopterBody" },
		glass = "GyrocopterGlass",
		spins = { { model = "GyrocopterRotor", at = v(0, 8.6, 1), motor = "MainRotorMotor" }, { model = "GyrocopterProp", at = v(0, 4.1, 3.8), motor = "PusherPropMotor" } },
		joints = {},
		radius = 1,
		seats = { v(0, 2.9, -2.6), v(0, 3.3, -0.3) },
		lamps = { { 0, 2.95, -6.93, 0.3 }, { -0.98, 2.49, -6.33, 0.14 }, { 0.98, 2.49, -6.33, 0.14 } },
	},
} :: { [string]: Rig }

-- Where a joint's model stands, measured from the chassis. The models face the other way, hence the half turns.
function Vehicles.pose(spec: Spec, joint: Joint, steer: number, roll: number): CFrame
	local down = CFrame.new(0, -spec.rideHeight, 0)
	local turned = CFrame.Angles(0, math.pi, 0)
	local lock = -steer * (joint.steers or 0)
	if joint.lean then
		local lean = math.rad(joint.lean)
		return down * CFrame.new(joint.at) * CFrame.fromAxisAngle(v(0, math.cos(lean), math.sin(lean)), lock) * CFrame.new(-joint.at) * turned
	elseif joint.tilt then
		return down * CFrame.new(joint.at) * turned * CFrame.Angles(-math.rad(joint.tilt), lock, 0)
	end
	local hub = CFrame.new(joint.at) * CFrame.Angles(0, lock, 0) * CFrame.Angles(-roll, 0, 0)
	if joint.fork then
		local fork = Vehicles.RIGS[spec.id].joints[joint.fork]
		return Vehicles.pose(spec, fork, steer, 0) * turned * hub * turned
	end
	return down * hub * if joint.at.X > 0 then CFrame.identity else turned
end

return Vehicles

--!strict
-- Shared 7DtD-inspired drivable vehicle definitions: Bicycle, Minibike, Motorcycle, and 4x4 Truck.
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
	rideHeight: number, -- from the ground to the middle of the chassis with the wheels just touching
	size: Vector3,
	color: Color3,
	accent: Color3,
}

local rgb = Color3.fromRGB

Vehicles.ORDER = { "bicycle", "minibike", "motorcycle", "truck" }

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
		fuelBurn = 0.9,
		trunkSlots = 15,
		seats = 1,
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
		fuelBurn = 1.25,
		trunkSlots = 18,
		seats = 1,
		rideHeight = 1.7,
		size = Vector3.new(2.8, 3.2, 7.6),
		color = rgb(42, 44, 48),
		accent = rgb(186, 46, 38),
	},
	truck = {
		id = "truck",
		name = "4x4 Truck",
		maxSpeed = 58,
		reverseSpeed = 18,
		turnRate = 1.55,
		accel = 42,
		fuelMax = 240,
		fuelBurn = 1.85,
		trunkSlots = 21,
		seats = 2,
		rideHeight = 2.1,
		size = Vector3.new(7.4, 5.2, 18.4),
		color = rgb(88, 94, 78),
		accent = rgb(134, 82, 48),
	},
} :: { [string]: Spec }

return Vehicles

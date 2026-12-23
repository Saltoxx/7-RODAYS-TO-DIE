--!strict
-- Shared 4-stud grid base-building catalog: block tiers, upgrade paths, damaged models,
-- structural integrity spans, traps, doors, stations, and grid snapping helpers.
local Building = {}

Building.GRID = 4 -- matches Roblox terrain voxels & Blender 4x4x4 building models
Building.REACH = 20 -- max placement / upgrade reach in studs

export type UpgradeStep = {
	to: string,
	cost: { { any } }, -- { { itemId, count }, ... }
}

export type Piece = {
	id: string,
	name: string,
	model: string,
	damagedModel: string?, -- swapped in automatically below 55% HP
	made: string, -- "wood" | "stone" | "metal"
	health: number,
	maxSpan: number, -- max horizontal grid steps from a grounded vertical column
	height: number, -- grid cells tall (1 = 4 studs, 2 = 8 studs)
	width: number, -- grid cells wide (1 = 4 studs, 2 = 8 studs)
	canSupport: boolean, -- true if this piece carries weight for blocks above/beside it
	pickupItem: string?, -- item returned if picked up undamaged (e.g. WoodFrame)
	repairItem: string, -- material used to repair
	repairFull: number, -- material units for a 0 -> 100% repair
	upgrade: UpgradeStep?,
	door: boolean?, -- [E] opens/closes 90 degrees
	storage: boolean?, -- [E] opens loot/storage UI
	climbable: boolean?, -- spawns invisible climbable truss
	trap: string?, -- "spikes" | "wire"
	light: string?, -- "fire" | "spot"
	noClipBullets: boolean?, -- true for bars/wire (visual indicator)
}

Building.PIECES = {
	-- CORE 5-TIER STRUCTURAL BLOCK CHAIN (Wood Frame -> Wood -> Cobblestone -> Concrete -> Steel)
	frame = {
		id = "frame",
		name = "Wood Frame",
		model = "WoodFrame",
		made = "wood",
		health = 100,
		maxSpan = 4,
		height = 1,
		width = 1,
		canSupport = true,
		pickupItem = "frame",
		repairItem = "wood",
		repairFull = 3,
		upgrade = { to = "plank", cost = { { "wood", 8 } } },
	},
	plank = {
		id = "plank",
		name = "Wood Block",
		model = "PlankBlock",
		damagedModel = "PlankBlockDamaged",
		made = "wood",
		health = 500,
		maxSpan = 6,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "wood",
		repairFull = 4,
		upgrade = { to = "cobble", cost = { { "stone", 10 } } },
	},
	cobble = {
		id = "cobble",
		name = "Cobblestone Block",
		model = "CobbleBlock",
		damagedModel = "CobbleBlockDamaged",
		made = "stone",
		health = 1500,
		maxSpan = 9,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "stone",
		repairFull = 8,
		upgrade = { to = "concrete", cost = { { "stone", 12 }, { "scrap", 4 } } },
	},
	concrete = {
		id = "concrete",
		name = "Concrete Block",
		model = "ConcreteBlock",
		damagedModel = "ConcreteBlockDamaged",
		made = "stone",
		health = 5000,
		maxSpan = 11,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "stone",
		repairFull = 10,
		upgrade = { to = "steel", cost = { { "scrap", 12 } } },
	},
	steel = {
		id = "steel",
		name = "Steel Block",
		model = "SteelBlock",
		damagedModel = "SteelBlockDamaged",
		made = "metal",
		health = 10000,
		maxSpan = 14,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "scrap",
		repairFull = 8,
	},

	-- PANELS & STAIRS
	panel = {
		id = "panel",
		name = "Wood Wall Panel",
		model = "PlankPanel",
		made = "wood",
		health = 400,
		maxSpan = 6,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "wood",
		repairFull = 4,
		upgrade = { to = "cpanel", cost = { { "stone", 10 } } },
	},
	cpanel = {
		id = "cpanel",
		name = "Concrete Wall Panel",
		model = "ConcretePanel",
		made = "stone",
		health = 3500,
		maxSpan = 10,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "stone",
		repairFull = 8,
	},
	stairs = {
		id = "stairs",
		name = "Wood Stairs",
		model = "PlankStairs",
		made = "wood",
		health = 450,
		maxSpan = 5,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "wood",
		repairFull = 4,
		upgrade = { to = "cstairs", cost = { { "stone", 10 } } },
	},
	cstairs = {
		id = "cstairs",
		name = "Concrete Stairs",
		model = "ConcreteStairs",
		made = "stone",
		health = 3500,
		maxSpan = 9,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "stone",
		repairFull = 8,
	},

	-- DOORS, BARS, BARRICADES & LADDERS
	door = {
		id = "door",
		name = "Wood Door",
		model = "WoodDoor",
		made = "wood",
		health = 450,
		maxSpan = 4,
		height = 2,
		width = 1,
		canSupport = false,
		repairItem = "wood",
		repairFull = 5,
		door = true,
		upgrade = { to = "sdoor", cost = { { "scrap", 14 } } },
	},
	sdoor = {
		id = "sdoor",
		name = "Steel Door",
		model = "SteelDoor",
		made = "metal",
		health = 4500,
		maxSpan = 6,
		height = 2,
		width = 1,
		canSupport = false,
		repairItem = "scrap",
		repairFull = 8,
		door = true,
	},
	bars = {
		id = "bars",
		name = "Iron Bars",
		model = "IronBars",
		made = "metal",
		health = 1400,
		maxSpan = 8,
		height = 1,
		width = 1,
		canSupport = true,
		repairItem = "scrap",
		repairFull = 5,
		noClipBullets = true,
	},
	barricade = {
		id = "barricade",
		name = "Window Barricade",
		model = "Barricade",
		made = "wood",
		health = 350,
		maxSpan = 4,
		height = 1,
		width = 1,
		canSupport = false,
		repairItem = "wood",
		repairFull = 3,
	},
	ladder = {
		id = "ladder",
		name = "Wood Ladder",
		model = "Ladder",
		made = "wood",
		health = 250,
		maxSpan = 4,
		height = 1,
		width = 1,
		canSupport = false,
		repairItem = "wood",
		repairFull = 3,
		climbable = true,
	},

	-- TRAPS & PERIMETER DEFENCES
	spikes = {
		id = "spikes",
		name = "Wood Spikes",
		model = "SpikeTrap",
		made = "wood",
		health = 120,
		maxSpan = 2,
		height = 1,
		width = 1,
		canSupport = false,
		repairItem = "wood",
		repairFull = 6,
		trap = "spikes",
	},
	wire = {
		id = "wire",
		name = "Barbed Wire",
		model = "BarbedWire",
		made = "metal",
		health = 70,
		maxSpan = 2,
		height = 1,
		width = 2,
		canSupport = false,
		repairItem = "scrap",
		repairFull = 4,
		trap = "wire",
	},
	sandbag = {
		id = "sandbag",
		name = "Sandbag Wall",
		model = "SandbagWall",
		made = "stone",
		health = 1200,
		maxSpan = 4,
		height = 1,
		width = 2,
		canSupport = false,
		repairItem = "stone",
		repairFull = 6,
	},
	palisade = {
		id = "palisade",
		name = "Wood Palisade",
		model = "Palisade",
		made = "wood",
		health = 900,
		maxSpan = 4,
		height = 2,
		width = 2,
		canSupport = false,
		repairItem = "wood",
		repairFull = 8,
	},

	-- BASE STATIONS & LIGHTS
	crate = {
		id = "crate",
		name = "Storage Crate",
		model = "StorageCrate",
		made = "wood",
		health = 400,
		maxSpan = 4,
		height = 1,
		width = 1,
		canSupport = false,
		repairItem = "wood",
		repairFull = 4,
		storage = true,
	},
	campfire = {
		id = "campfire",
		name = "Campfire",
		model = "Campfire",
		made = "stone",
		health = 250,
		maxSpan = 2,
		height = 1,
		width = 1,
		canSupport = false,
		repairItem = "stone",
		repairFull = 4,
		light = "fire",
	},
	floodlight = {
		id = "floodlight",
		name = "Floodlight",
		model = "Floodlight",
		made = "metal",
		health = 350,
		maxSpan = 4,
		height = 2,
		width = 1,
		canSupport = false,
		repairItem = "scrap",
		repairFull = 4,
		light = "spot",
	},
} :: { [string]: Piece }

-- Snaps a world hit point + surface normal onto integer 4-stud grid coordinates (gx, gy, gz).
-- Bottom of cell (gx, gy, gz) sits at y = gy * GRID, centered horizontally at (gx * GRID, gz * GRID).
function Building.snap(hitPos: Vector3, normal: Vector3): (number, number, number)
	local nudged = hitPos + normal * (Building.GRID * 0.42)
	local gx = math.round(nudged.X / Building.GRID)
	local gy = math.floor(nudged.Y / Building.GRID)
	local gz = math.round(nudged.Z / Building.GRID)
	return gx, gy, gz
end

function Building.gridToWorld(gx: number, gy: number, gz: number): Vector3
	return Vector3.new(gx * Building.GRID, gy * Building.GRID, gz * Building.GRID)
end

function Building.key(gx: number, gy: number, gz: number): string
	return `{gx},{gy},{gz}`
end

function Building.cellCFrame(gx: number, gy: number, gz: number, rotSteps: number): CFrame
	local yaw = math.rad((rotSteps % 4) * 90)
	return CFrame.new(Building.gridToWorld(gx, gy, gz)) * CFrame.Angles(0, yaw, 0)
end

return Building

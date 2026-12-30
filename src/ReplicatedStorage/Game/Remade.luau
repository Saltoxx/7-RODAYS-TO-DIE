--!strict
-- Things with a model of their own, made in blender/models/remake.py, and the size each is held at.
-- Until a model is imported into ServerStorage.Buildings, the stand-in named in Items, Building or Vehicles is used.
local MODELS: { [string]: { any } } = {
	arrows = { "StoneArrows", 0.6 },
	bolts = { "IronBolts", 0.6 },
	molotov = { "FireJar", 0.4 },
	pipebomb = { "PipeBomb", 0.45 },
	grenade = { "FragGrenade", 0.32 },
	stew = { "MeatStew", 0.4 },
	firstaid = { "FirstAidKit", 0.45 },
	honey = { "HoneyJar", 0.36 },
	wrap = { "ClothBandage", 0.36 },
	broth = { "HotBroth", 0.36 },
	honeysoup = { "HoneySoup", 0.36 },
	splint = { "Splint", 0.6 },
	dustmask = { "DustMask", 0.36 },
	trailmix = { "TrailMix", 0.34 },
	coffee = { "BlackCoffee", 0.32 },
	yucca = { "YuccaJuice", 0.38 },
	forgediron = { "ForgedIron", 0.5 },
	forgedsteel = { "ForgedSteel", 0.5 },
	gunpowder = { "Gunpowder", 0.36 },
	mag_forge = { "MagForgeAhead", 0.52 },
	mag_guns = { "MagGunsmithWeekly", 0.52 },
	mag_vehicles = { "MagVehicleAdventures", 0.52 },
	mag_cooking = { "MagHomeCooking", 0.52 },
	mag_medical = { "MagFieldCare", 0.52 },
	mag_traps = { "MagElectricalTraps", 0.52 },
	bedroll = { "Bedroll", 0.22 },
	claimblock = { "LandClaimBlock", 0.2 },
	wiretool = { "WireTool", 0.5 },
	efence = { "ElectricFencePost", 0.2 },
	bladetrap = { "BladeTrap", 0.2 },
	darttrap = { "DartTrap", 0.2 },
	turret = { "AutoTurret", 0.2 },
	bicycle = { "BicycleBody", 0.16 },
	minibike = { "MinibikeBody", 0.16 },
	motorcycle = { "MotorcycleBody", 0.14 },
	truck = { "TruckBody", 0.07 },
	mod_suppressor = { "ModSuppressor", 0.45 },
	mod_extmag = { "ModExtMag", 0.4 },
	mod_grip = { "ModGrip", 0.36 },
	mod_radremover = { "ModRadRemover", 0.4 },
	-- blender/models/survival_items.py
	rawmeat = { "RawMeat", 0.42 },
	grilledmeat = { "GrilledMeat", 0.42 },
	boiledmeat = { "BoiledMeat", 0.4 },
	corn = { "CornEar", 0.42 },
	yuccafruit = { "YuccaFruit", 0.36 },
	herbs = { "GoldenrodHerbs", 0.42 },
	herbaltea = { "GoldenrodTea", 0.34 },
	leather = { "LeatherHide", 0.42 },
	corn_seed = { "CornSeeds", 0.42 },
	yucca_seed = { "YuccaSeeds", 0.42 },
	herbs_seed = { "HerbSeeds", 0.42 },
	ammo44 = { "Ammo44", 0.42 },
	rockets = { "HERocket", 0.55 },
	timedcharge = { "TimedCharge", 0.42 },
	concrete_mix = { "ConcreteMix", 0.42 },
	lockpick = { "Lockpick", 0.36 },
	repairkit = { "RepairKit", 0.45 },
	cookingpot = { "CookingPot", 0.5 },
	crucible = { "Crucible", 0.45 },
	mod_burningshaft = { "ModBurningShaft", 0.42 },
	mod_weightedhead = { "ModWeightedHead", 0.42 },
	-- blender/models/homestead.py and base_camp.py
	cementmixer = { "CementMixer", 0.18 },
	chemstation = { "ChemistryStation", 0.13 },
	dewcollector = { "DewCollector", 0.18 },
	farmplot = { "FarmPlot", 0.2 },
	-- blender/models/weapons_endgame.py; the magnum is held a little larger than life, like the pistol
	magnum = { "Magnum44", 1.24 },
	smg5 = { "SMG5", 1 },
	rocketlauncher = { "RocketLauncher", 1 },
	chainsaw = { "Chainsaw", 1 },
	gyrocopter = { "GyrocopterBody", 0.08 },
}
for set, name in { rogue = "Rogue", scav = "Scav", miner = "Miner", cmd = "Commando" } do
	for part, scale in { head = 0.55, chest = 0.65, gloves = 0.45, boots = 0.5 } do
		MODELS[`armor_{set}_{part}`] = { `Armor{name}{part:sub(1, 1):upper()}{part:sub(2)}`, scale }
	end
end

-- The model in `store` that was made for this id and the size to hold it at, or nothing.
return function(store: Instance, id: string): (Instance?, number)
	local entry = MODELS[id]
	return if entry then store:FindFirstChild(entry[1]) else nil, if entry then entry[2] else 1
end

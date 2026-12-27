--!strict
-- The plane and the crate under its parachute, as everybody sees them. The server only says where and when (attribute Flight on
-- workspace.Airdrops); each client moves its own copies every frame, so nothing jumps, and the real crate appears where it lands.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Flight = {}

local SPEED = 120 -- studs a second
local REACH = 1700 -- how far before and behind the spot it is seen
local HEIGHT = 300 -- above the ground at the spot
local RAMP = 17 -- the crate leaves by the back door, this far behind the middle of the plane
local SINK = 24 -- the crate, studs a second
local BELLY = 9

Flight.DROP_AT = (REACH + RAMP) / SPEED -- seconds after the start
Flight.FALL = (HEIGHT - BELLY) / SINK

local v, rgb, M = Vector3.new, Color3.fromRGB, Enum.Material
local HUBS = { v(-15, 4.3, -15.75), v(15, 4.3, -15.75) }

local function new(parent: Instance, name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material, mesh: Enum.MeshType?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, at, color, material
	p.Shape = shape or Enum.PartType.Block
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	if mesh then
		local m = Instance.new("SpecialMesh")
		m.MeshType = mesh
		m.Parent = p
	end
	p.Parent = parent
	return p
end

-- Until the plane from Blender is imported (CargoPlaneBody, CargoPlaneWings, CargoPlaneProp): the same shape out of parts.
local function builtPlane(plane: Model)
	local green, worn, pale, dark, band = rgb(92, 98, 76), rgb(108, 106, 82), rgb(134, 136, 128), rgb(34, 38, 40), rgb(168, 92, 50)
	local ball, tube = Enum.MeshType.Sphere, Enum.PartType.Cylinder
	local along = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder lies along X
	local function add(name: string, size: Vector3, at: CFrame, color: Color3, mesh: Enum.MeshType?, shape: Enum.PartType?, material: Enum.Material?): Part
		return new(plane, name, size, at, color, material or M.Metal, mesh, shape)
	end
	add("Fuselage", v(28, 10, 10), CFrame.new(0, 0, -6) * along, green, nil, tube)
	add("Nose", v(9.98, 9.98, 23), CFrame.new(0, 0, -19.6), green, ball)
	add("Tail", v(9.96, 9.6, 52), CFrame.new(0, 0.6, 8) * CFrame.Angles(math.rad(5), 0, 0), green, ball)
	add("Belly", v(9.4, 9.4, 40), CFrame.new(0, -0.55, -8), pale, ball)
	add("Radome", v(3, 3, 3), CFrame.new(0, 0, -30), dark, ball)
	add("Cockpit", v(7.6, 6.4, 9), CFrame.new(0, 2.1, -23.6), dark, ball, nil, M.SmoothPlastic)
	for _, z in { -17, -13, -9, 1, 5 } do
		add("Windows", v(9.7, 1.3, 1.1), CFrame.new(0, 1.7, z), dark, nil, nil, M.SmoothPlastic)
	end
	add("TailBand", v(2, 7.5, 7.5), CFrame.new(0, 2.4, 25) * along, band, nil, tube)
	add("TailEnd", v(7.2, 7, 18), CFrame.new(0, 2.8, 25), worn, ball)
	add("RampHole", v(5, 0.6, 12), CFrame.new(0, -2.9, 14.5) * CFrame.Angles(math.rad(-17), 0, 0), dark, nil, nil, M.SmoothPlastic)
	add("Ramp", v(5, 0.35, 8.4), CFrame.new(0, -6.4, 11.8) * CFrame.Angles(math.rad(29), 0, 0), rgb(96, 96, 90))
	for _, s in { -1, 1 } do
		add("GearPod", v(4, 3.8, 18), CFrame.new(s * 4.4, -3.2, -1), pale, ball)
		add("Wing", v(37, 1.5, 9.4), CFrame.new(s * 18.5, 5.4, -2.6) * CFrame.Angles(0, 0, s * math.rad(2)), green)
		add("WingEdge", v(37, 1.5, 1.5), CFrame.new(s * 18.5, 5.4, -7.3) * CFrame.Angles(0, 0, s * math.rad(2)), worn, nil, tube)
		add("WingBand", v(3, 1.62, 9.6), CFrame.new(s * 33, 5.92, -2.6) * CFrame.Angles(0, 0, s * math.rad(2)), band)
		add("WingTip", v(13, 1.46, 9.3), CFrame.new(s * 37, 6.05, -2.7) * CFrame.Angles(0, 0, s * math.rad(2)), green, ball)
		add("Engine", v(3.8, 4, 20), CFrame.new(s * 15, 4.3, -6), worn, ball)
		add("Cowl", v(6, 3.6, 3.6), CFrame.new(s * 15, 4.3, -12.3) * along, worn, nil, tube)
		add("Intake", v(0.3, 2.8, 2.8), CFrame.new(s * 15, 4.3, -15.3) * along, dark, nil, tube)
		add("Exhaust", v(2.6, 0.8, 0.8), CFrame.new(s * 17.1, 3.5, -6) * along, rgb(74, 54, 44), nil, tube)
		add("Stabiliser", v(15, 0.8, 6), CFrame.new(s * 8, 5.2, 27.6) * CFrame.Angles(0, -s * math.rad(7), 0), green)
	end
	-- The fin leans back: a wedge in front of an upright slab
	add("Fin", v(1, 12, 6), CFrame.new(0, 11, 30), green)
	local lean = Instance.new("WedgePart")
	lean.Name, lean.Size, lean.CFrame, lean.Color, lean.Material = "FinFront", v(0.98, 12, 7), CFrame.new(0, 11, 23.5), green, M.Metal
	lean.Anchored, lean.CanCollide, lean.CanTouch, lean.CanQuery = true, false, false, false
	lean.Parent = plane
	add("FinBand", v(1.1, 2, 6.1), CFrame.new(0, 14.5, 30), band)
end

local function plain(part: BasePart)
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
end

local function buildPlane(): (Model, { { model: Model, hub: Vector3 } })
	local models = ReplicatedStorage:FindFirstChild("AirdropModels")
	local plane = Instance.new("Model")
	plane.Name = "CargoPlane"
	local real = models and models:FindFirstChild("CargoPlaneBody") and models:FindFirstChild("CargoPlaneWings") and models:FindFirstChild("CargoPlaneProp")
	local function put(name: string, parent: Instance)
		local copy = ((models :: Instance):FindFirstChild(name) :: Instance):Clone()
		for _, d in copy:GetDescendants() do
			if d:IsA("BasePart") then
				plain(d)
				d.CFrame = CFrame.Angles(0, math.pi, 0) * d.CFrame -- kept round their own zero; Blender's front is Roblox's back
			end
		end
		copy.Parent = parent
	end
	if real then
		put("CargoPlaneBody", plane)
		put("CargoPlaneWings", plane)
	else
		builtPlane(plane)
	end
	for _, side in { -1, 1 } do
		local color = if side < 0 then rgb(255, 64, 52) else rgb(64, 255, 96)
		local light = new(plane, "NavLight", v(0.7, 0.7, 0.9), CFrame.new(side * 43, 6.5, -3.4), color, M.Neon, Enum.MeshType.Sphere)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Brightness, glow.Range = color, 3, 24
		glow.Parent = light
	end
	plane.WorldPivot = CFrame.identity
	local props = {}
	for _, hub in HUBS do
		local prop = Instance.new("Model")
		prop.Name = "Propeller"
		if real then
			put("CargoPlaneProp", prop)
		else
			new(prop, "Spinner", v(2, 2, 4), CFrame.identity, rgb(168, 92, 50), M.Metal, Enum.MeshType.Sphere)
			for i = 0, 3 do
				local turn = CFrame.Angles(0, 0, i * math.pi / 2)
				new(prop, "Blade", v(1.1, 5.4, 0.22), turn * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.rad(35), 0), rgb(44, 44, 45), M.Metal)
				new(prop, "BladeTip", v(1.12, 0.5, 0.24), turn * CFrame.new(0, 5.9, 0) * CFrame.Angles(0, math.rad(35), 0), rgb(176, 140, 56), M.Metal)
			end
		end
		prop.WorldPivot = CFrame.identity
		prop.Parent = plane
		table.insert(props, { model = prop, hub = hub })
	end
	return plane, props
end

-- A round canopy of cloth panels with lines down to the crate. Its foot is at the middle of the crate.
local function buildCrate(): Model
	local load = Instance.new("Model")
	load.Name = "FallingCrate"
	local models = ReplicatedStorage:FindFirstChild("AirdropModels")
	local source = models and models:FindFirstChild("StorageCrate") :: Model?
	if source then
		local crate = source:Clone()
		for _, d in crate:GetDescendants() do
			if d:IsA("BasePart") then
				plain(d)
			elseif d:IsA("SurfaceAppearance") then
				d.Color = rgb(255, 148, 52)
			end
		end
		crate:PivotTo(CFrame.identity)
		crate.Parent = load
	else
		new(load, "Crate", v(4.2, 3, 3.2), CFrame.identity, rgb(235, 134, 42), M.Metal)
	end
	local colors = { rgb(206, 198, 176), rgb(176, 98, 56) }
	local n = 12
	for i = 1, n do
		local turn = CFrame.Angles(0, i / n * 2 * math.pi, 0)
		local last = v(0, 17.2, 0)
		for ring, spot in { v(0, 16.6, -3.4), v(0, 14.6, -6.2), v(0, 11.6, -7.6) } do -- three rows of panels, top to rim
			local wide = -spot.Z * math.tan(math.pi / n) * 2 + 0.1
			local middle = (last + spot) / 2
			new(load, "Panel", v(wide, 0.14 + ring * 0.02, (spot - last).Magnitude + 0.15), turn * CFrame.lookAt(middle, spot), colors[i % 2 + 1], M.Fabric)
			last = spot
		end
		if i % 2 == 0 then
			local foot, rim = v(math.sin(-i / n * 2 * math.pi) * 1.2, 1.4, -math.cos(i / n * 2 * math.pi) * 0.9), (turn * CFrame.new(0, 11.6, -7.6)).Position
			new(load, "Line", v(0.08, 0.08, (rim - foot).Magnitude), CFrame.lookAt((foot + rim) / 2, rim), rgb(120, 114, 100), M.Fabric)
		end
	end
	load.WorldPivot = CFrame.identity
	return load
end

local function fly(info: { x: number, y: number, z: number, heading: number, start: number })
	local spot = v(info.x, info.y, info.z)
	local ahead = v(math.cos(info.heading), 0, math.sin(info.heading))
	local plane, props = buildPlane()
	local load: Model? = nil
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local t = workspace:GetServerTimeNow() - info.start
		local gone = t * SPEED - REACH
		if gone < REACH then
			local at = spot + ahead * gone + v(0, HEIGHT, 0)
			local cf = CFrame.lookAt(at, at + ahead) * CFrame.Angles(math.sin(t * 0.5) * 0.012, 0, math.sin(t * 0.7) * 0.025) -- heavy, but not on rails
			plane:PivotTo(cf)
			for i, prop in props do
				prop.model:PivotTo(cf * CFrame.new(prop.hub) * CFrame.Angles(0, 0, t * 23 + i))
			end
			plane.Parent = workspace.CurrentCamera
		else
			plane:Destroy()
		end
		local fallen = t - Flight.DROP_AT
		if fallen >= 0 and fallen < Flight.FALL + 0.2 then -- a moment longer, until the real one is here
			load = load or buildCrate()
			local swing = 0.07 * math.clamp((Flight.FALL - fallen) / 2, 0, 1)
			local y = math.max(0.1, HEIGHT - BELLY - fallen * SINK);
			(load :: Model):PivotTo(CFrame.new(spot + v(0, y, 0)) * CFrame.Angles(math.sin(t * 1.7) * swing, 0, math.cos(t * 1.3) * swing));
			(load :: Model).Parent = workspace.CurrentCamera
		elseif load then
			load:Destroy()
			load = nil
		end
		if gone >= REACH and fallen >= Flight.FALL + 0.2 then
			connection:Disconnect()
		end
	end)
end

function Flight.start()
	local folder = workspace:WaitForChild("Airdrops")
	local function changed()
		local text = folder:GetAttribute("Flight")
		if type(text) == "string" then
			local info = HttpService:JSONDecode(text)
			if workspace:GetServerTimeNow() - info.start < 2 * REACH / SPEED then
				fly(info)
			end
		end
	end
	folder:GetAttributeChangedSignal("Flight"):Connect(changed)
	changed()
end

return Flight

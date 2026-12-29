--!strict
-- Puts a skin on a model, and takes it off again. Only colour, material, SurfaceAppearance and mesh are ever touched. Runs on clients.
local CollectionService = game:GetService("CollectionService")

local Registry = require(script.Parent.Registry)

local Painter = {}
Painter.TAG = "Skinnable"

-- A painted part carries how it was made: these attributes, and a folder with the SurfaceAppearance if that had to come off.
-- (A weak table loses instances that no script holds, and the look with them.)
local COLOR, MATERIAL, TINT, SHELF = "MadeColor", "MadeMaterial", "MadeTint", "MadeSurface"
local MESH = "MadeMesh"
local made: { [string]: MeshPart } = {} -- a bare copy of each mesh that was swapped, by its MeshId, to put it back from

-- Which component a part is. Nothing for what no skin may paint. A weapon is one mesh today, and all of it is "body".
local function component(part: BasePart, item: string): string?
	if not table.find(Registry.GROUPS[item], "vehicle") then
		return "body"
	elseif part.Name:find("Body$") or part.Name:find("Cab$") then
		return "body"
	end
	for _, name in { "Fork", "Wheel", "Steering", "Glass" } do -- keep their own look unless a skin names them
		if part.Name:find(name .. "$") then
			return name:lower()
		end
	end
	return nil
end

-- A surface that repeats needs a mesh laid out for it. Cosmetics.Meshes may hold one under the part's own name.
local function wear(part: BasePart)
	local meshes = script.Parent:FindFirstChild("Meshes")
	local camo = meshes and meshes:FindFirstChild(part.Name)
	if not part:IsA("MeshPart") or not camo or not camo:IsA("MeshPart") then
		return
	end
	local id = part.MeshId
	if not made[id] then
		local bare = part:Clone()
		bare:ClearAllChildren()
		made[id] = bare
	end
	part:SetAttribute(MESH, id)
	part:ApplyMesh(camo)
end

local function restore(part: BasePart)
	local color = part:GetAttribute(COLOR)
	if not color then
		return
	end
	part.Color, part.Material = color :: Color3, (Enum.Material :: any)[part:GetAttribute(MATERIAL)]
	local mesh = part:GetAttribute(MESH) :: string?
	if mesh and made[mesh] then
		(part :: MeshPart):ApplyMesh(made[mesh])
	end
	local surface = part:FindFirstChildOfClass("SurfaceAppearance")
	local shelf = part:FindFirstChild(SHELF)
	if shelf then
		if surface then -- the skin's own
			surface:Destroy()
		end
		surface = shelf:FindFirstChildOfClass("SurfaceAppearance")
		if surface then
			surface.Parent = part
		end
		shelf:Destroy()
	end
	local tint = part:GetAttribute(TINT)
	if surface and tint then
		surface.Color = tint :: Color3
	elseif surface then -- it never had one
		surface:Destroy()
	end
	for _, name in { COLOR, MATERIAL, TINT, MESH } do
		part:SetAttribute(name, nil)
	end
end

-- skin: an id, or nil for Default. One that is gone, switched off or does not fit is Default too.
function Painter.paint(model: Instance, item: string, skin: string?)
	local paint = Registry.shown(skin, item)
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		restore(part)
		local name = if paint then component(part, item) else nil
		local layer = if paint and name then paint.paint[part.Name] or paint.paint[name] else nil
		if not layer then
			continue
		end
		local surface = part:FindFirstChildOfClass("SurfaceAppearance")
		part:SetAttribute(COLOR, part.Color)
		part:SetAttribute(MATERIAL, part.Material.Name)
		part:SetAttribute(TINT, if surface then surface.Color else nil)
		local ready = layer.surface and script.Parent:FindFirstChild("Surfaces")
		local swap = ready and ready:FindFirstChild(layer.surface) :: SurfaceAppearance?
		if surface and (swap or layer.color or layer.material) then
			local shelf = Instance.new("Folder")
			shelf.Name = SHELF
			surface.Parent = shelf
			shelf.Parent = part
			surface = nil
		end
		if swap then
			local new = swap:Clone()
			new.Parent = part
			surface = new
			wear(part)
		end
		part.Color, part.Material = layer.color or part.Color, layer.material or part.Material
		if layer.tint then
			if surface then
				surface.Color = layer.tint
			else
				part.Color = layer.tint
			end
		end
	end
end

-- Keeps everything in the world that the server tagged painted as its Item and Skin attributes say:
-- what survivors hold, and what lies on the ground. Call once.
function Painter.watch()
	local conns: { [Instance]: { RBXScriptConnection } } = {}
	local function drop(model: Instance)
		for _, conn in conns[model] or {} do
			conn:Disconnect()
		end
		conns[model] = nil
	end
	local function follow(model: Instance)
		drop(model)
		local waiting = false
		local function paint()
			if waiting then
				return
			end
			waiting = true
			task.defer(function()
				waiting = false
				local item = model:GetAttribute("Item")
				if conns[model] and Registry.supports(item) then
					Painter.paint(model, item :: string, model:GetAttribute("Skin") :: string?)
				end
			end)
		end
		conns[model] = {
			model:GetAttributeChangedSignal("Skin"):Connect(paint),
			model.DescendantAdded:Connect(function(new) -- parts can stream in after their model
				if new:IsA("BasePart") then
					paint()
				end
			end),
		}
		paint()
	end
	CollectionService:GetInstanceAddedSignal(Painter.TAG):Connect(follow)
	CollectionService:GetInstanceRemovedSignal(Painter.TAG):Connect(drop)
	for _, model in CollectionService:GetTagged(Painter.TAG) do
		follow(model)
	end
end

return Painter

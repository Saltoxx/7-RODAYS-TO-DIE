--!strict
-- Item pictures: the real models, seen in small windows. The server puts one clean copy of each in ReplicatedStorage.Props.
local ContentProvider = game:GetService("ContentProvider")
local Items = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Items"))
local Painter = require(game:GetService("ReplicatedStorage"):WaitForChild("Cosmetics"):WaitForChild("Painter"))
local props = game:GetService("ReplicatedStorage"):WaitForChild("Props")

-- Warm up every prop mesh and texture once so opening craft or loot never shows blank icons.
task.spawn(function()
	local assets: { Instance } = {}
	for _, child in props:GetDescendants() do
		if child:IsA("MeshPart") or child:IsA("SurfaceAppearance") then
			table.insert(assets, child)
		end
	end
	if #assets > 0 then
		pcall(ContentProvider.PreloadAsync, ContentProvider, assets)
	end
end)

local rad = math.rad
local GUN_LONG = CFrame.Angles(0, 0, rad(30)) * CFrame.Angles(rad(6), rad(-82), 0) -- rifles/shotguns diagonal barrel up-right
local GUN_HAND = CFrame.Angles(0, 0, rad(14)) * CFrame.Angles(rad(8), rad(-78), 0) -- pistol barrel up-right
local TOOL = CFrame.Angles(0, 0, rad(-42)) * CFrame.Angles(0, rad(-78), 0) -- hafts run corner to corner, blade/head up-right
local LANTERN = CFrame.Angles(rad(14), rad(-28), 0)
local FLAT = CFrame.Angles(rad(34), rad(212), 0) -- piles/bundles pitched so they read clearly in small slots
local STAND = CFrame.Angles(rad(22), rad(205), 0)

local FLAT_IDS = { wood = true, stone = true, scrap = true, cloth = true, nails = true, tape = true }

local ItemModels = {}

local function angleFor(id: string, item: Items.Item): CFrame
	if item.ammo then
		return if id == "pistol" then GUN_HAND else GUN_LONG
	elseif item.uses then
		return TOOL
	elseif id == "lantern" then
		return LANTERN
	elseif FLAT_IDS[id] then
		return FLAT
	end
	return STAND
end

function ItemModels.show(view: ViewportFrame, id: string?, skin: string?)
	if view:GetAttribute("Item") == id then
		if id and view:GetAttribute("Skin") ~= skin then
			view:SetAttribute("Skin", skin)
			Painter.paint(view, id, skin)
		end
		return
	end
	view:SetAttribute("Item", id)
	view:SetAttribute("Skin", if id then skin else nil)
	view:ClearAllChildren()
	if not id then
		return
	end
	local item = Items.ALL[id]
	local model = (props:WaitForChild(id) :: Model):Clone()
	model:PivotTo(angleFor(id, item))
	if skin then
		Painter.paint(model, id, skin)
	end
	model.Parent = view

	-- fit the camera to the model's outline, so every item fills its slot
	local box, size = model:GetBoundingBox()
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for corner = 0, 7 do
		local p = box * (size / 2 * Vector3.new(corner % 2 * 2 - 1, corner // 2 % 2 * 2 - 1, corner // 4 * 2 - 1))
		low, high = low:Min(p), high:Max(p)
	end
	local middle, span = (low + high) / 2, math.max(high.X - low.X, high.Y - low.Y)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 12
	camera.CFrame = CFrame.new(middle.X, middle.Y, high.Z + span * 0.47 / math.tan(rad(6)))
	camera.Parent = view
	view.CurrentCamera = camera
end

function ItemModels.new(parent: Instance, position: UDim2, size: UDim2): ViewportFrame
	local view = Instance.new("ViewportFrame")
	view.Name = "Item"
	view.AnchorPoint = Vector2.new(0.5, 0.5)
	view.Position = position
	view.Size = size
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(215, 210, 202)
	view.LightColor = Color3.fromRGB(255, 248, 232)
	view.LightDirection = Vector3.new(-0.55, -0.75, -1)
	view.ZIndex = 2
	view.Parent = parent
	return view
end

return ItemModels

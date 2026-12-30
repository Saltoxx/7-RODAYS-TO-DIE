--!strict
-- The box around the cell of ground that a digging tool will hit, or that dirt in hand will fill.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Items = require(script.Parent.Items)
local Building = require(script.Parent.Building)
local Digging = require(script.Parent.Digging)

local me = Players.LocalPlayer
local CAN, CANNOT, FILL = Color3.fromRGB(238, 174, 46), Color3.fromRGB(228, 54, 46), Color3.fromRGB(82, 214, 114)

local DigPreview = {}

function DigPreview.new(state: any, act: any)
	local self = {}
	local camera = workspace.CurrentCamera :: Camera
	local cell: Vector3? = nil
	local why: string?, label: string? = nil, nil
	local filling, asked, askedAt = false, nil :: Vector3?, -1

	local block = Instance.new("Part")
	block.Name = "_DigCell"
	block.Anchored, block.CanCollide, block.CanQuery, block.CanTouch, block.CastShadow = true, false, false, false, false
	block.Size, block.Transparency = Vector3.one * 3.96, 1
	local box = Instance.new("SelectionBox")
	box.LineThickness, box.SurfaceTransparency, box.Adornee = 0.025, 0.88, block
	box.Parent = block

	-- The cell a swing would hit, for Hands: it goes to the server with the blow.
	function self.cell(): Vector3?
		return if filling then nil else cell
	end
	function self.hard(): boolean
		return label == "Rock"
	end
	function self.active(): boolean
		return filling
	end
	function self.fill()
		if cell then
			act.play("place")
			act.send("fill", cell)
		end
	end
	function self.hint(): (string?, string?)
		if not cell then
			return if filling then "Aim at the ground of a hole to fill it" else nil, nil
		elseif filling then
			return "[LMB] Put the dirt back", nil
		end
		return why, nil
	end

	RunService:BindToRenderStep("DigPreview", Enum.RenderPriority.Camera.Value + 4, function()
		local stack = state.belt[state.held]
		local item = stack and Items.ALL[stack.id]
		local digs = item and (item.dig or item.fills)
		filling = digs and item.fills == true or false
		cell = nil
		local bulge = Vector3.zero
		if digs and me.Character and not (state.lobby or state.menuOpen or state.adminOpen or state.mapOpen or state.driving) then
			local params = RaycastParams.new()
			params.RespectCanCollide = true
			params.FilterDescendantsInstances = { me.Character, camera, workspace:FindFirstChild("_Viewmodel") :: Instance }
			local reach = item.reach or Building.REACH / 2
			local hit = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * reach, params)
			if hit then
				local ground, open = Digging.aim(camera.CFrame.Position, camera.CFrame.LookVector, reach, hit)
				cell = if filling then open else ground
				if ground and open and not filling then
					-- the cell lies in the ground: its box comes out on the side one looks at, just past the surface there
					local out = open - ground
					local axis = if math.abs(out.Y) >= math.max(math.abs(out.X), math.abs(out.Z)) then Vector3.yAxis elseif math.abs(out.X) >= math.abs(out.Z) then Vector3.xAxis else Vector3.zAxis
					axis *= if out:Dot(axis) < 0 then -1 else 1
					local past = (hit.Position - Digging.middle(ground)):Dot(axis) - 2
					bulge = axis * math.clamp(past + 0.1, if axis.Y > 0 then 0.15 else 0.75, 2.5)
				end
			end
		end
		if not cell then
			block.Parent = nil
			return
		end
		if cell ~= asked or os.clock() - askedAt > 0.4 then
			asked, askedAt = cell, os.clock()
			why, label = nil, nil
			if not filling then
				local ground = Digging.look(cell)
				label = if ground.hard then "Rock" else "Soil"
				why = if ground.wet then "Water would pour in here" else Digging.kept(cell)
			end
		end
		block.Size = Vector3.one * 3.96 + bulge:Abs()
		block.CFrame = CFrame.new(Digging.middle(cell) + bulge / 2)
		box.Color3 = if filling then FILL elseif why then CANNOT else CAN
		box.SurfaceColor3 = box.Color3
		block.Parent = workspace
	end)
	return self
end

return DigPreview

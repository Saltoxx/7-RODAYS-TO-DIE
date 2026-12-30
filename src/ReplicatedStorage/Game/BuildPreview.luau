--!strict
-- The ghost of the piece in hand. Placement picks where it goes and says why it may not; this only draws it.
-- Green: stands firm. Amber: far from solid ground. Red: cannot go there.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Items = require(GameFolder:WaitForChild("Items"))
local Building = require(GameFolder:WaitForChild("Building"))
local Placement = require(GameFolder:WaitForChild("Placement"))
local Sounds = require(GameFolder:WaitForChild("Sounds"))

local props = ReplicatedStorage:WaitForChild("Props")
local me = Players.LocalPlayer

local COLOR_OK = Color3.fromRGB(82, 214, 114)
local COLOR_STRAIN = Color3.fromRGB(238, 174, 46)
local COLOR_BAD = Color3.fromRGB(228, 54, 46)

local BuildPreview = {}

function BuildPreview.new(state: any, act: any)
	task.spawn(function()
		Placement.watch(workspace:WaitForChild("PlayerBase"))
	end)
	local camera = workspace.CurrentCamera :: Camera
	local self = {}

	local ghost: Model? = nil
	local highlight: Highlight? = nil
	local frame = Instance.new("SelectionBox") -- low graphics settings do not draw highlights
	frame.LineThickness, frame.Transparency = 0.03, 0.25
	frame.Parent = workspace.CurrentCamera
	local ghostItemId: string? = nil
	local rot = 0
	local target: Placement.Target? = nil
	local ghostMount: string? = nil -- what the ghost is stretched to
	local ghostTurn = 0

	local function clearGhost()
		if ghost then
			ghost:Destroy()
		end
		ghost, highlight, ghostItemId, target = nil, nil, nil, nil
		frame.Adornee = nil
	end

	local function ensureGhost(itemId: string, piece: Building.Piece, mount: string?, turn: number)
		if ghostItemId == itemId and ghost and ghost.Parent and ghostMount == mount and ghostTurn == turn % 2 then
			return
		end
		if ghostItemId ~= itemId then
			rot = 0
		end
		local keep = target
		clearGhost()
		target = keep
		local item = Items.ALL[itemId]
		local src = props:FindFirstChild(itemId)
		if not item or not src or not src:IsA("Model") then
			return
		end
		local clone = src:Clone()
		clone.Name = "_BuildPreview"
		-- Scale back up from held prop scale to full 1:1 world grid size
		local invScale = 1 / (src:GetAttribute("Shown") :: number? or 1)
		clone:ScaleTo(clone:GetScale() * invScale)
		for _, d in clone:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.CastShadow = false
				d.Transparency = 0.45
			end
		end
		-- A held prop's pivot is its grip. A ghost stands on its bottom centre, like the piece itself.
		if not src:GetAttribute("Built") then
			local part = clone:FindFirstChildWhichIsA("BasePart", true) :: BasePart
			clone.PrimaryPart = part
			part.PivotOffset = CFrame.new(0, -part.Size.Y / 2, 0)
		end
		Placement.stretch(clone, piece, mount, turn)
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 0.55
		hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = clone
		hl.Parent = clone
		clone.Parent = workspace
		frame.Adornee = clone
		ghost, highlight, ghostItemId, ghostMount, ghostTurn = clone, hl, itemId, mount, turn % 2
	end

	local function heldPiece(): (string?, Building.Piece?)
		if state.lobby or state.menuOpen or state.adminOpen or state.driving then
			return nil, nil
		end
		local stack = state.belt[state.held]
		local item = stack and Items.ALL[stack.id]
		if stack and item and item.place then
			return stack.id, Building.PIECES[item.place]
		end
		return nil, nil
	end

	function self.active(): boolean
		local _, piece = heldPiece()
		return piece ~= nil
	end

	function self.rotate()
		if not self.active() then
			return
		end
		rot = (rot + 1) % 4
		Sounds.play("dry", camera, 1.2)
	end

	function self.tryPlace(): boolean
		local _, piece = heldPiece()
		if not piece or not target then
			return false
		end
		if target.status == "blocked" or target.status == "collapse" then
			act.say(target.reason or "That cannot go there", Color3.fromRGB(228, 68, 56))
			Sounds.play("dry", camera, 0.75)
			return true
		end
		act.play("place")
		act.send("place", target.gx, target.gy, target.gz, target.rot, target.mount)
		return true
	end

	-- What the ghost shows, for the tests.
	function self.target(): Placement.Target?
		return target
	end

	function self.hint(): (string?, string?)
		local _, piece = heldPiece()
		if not piece then
			return nil, nil
		end
		local turn = if #piece.mounts == 0 then nil else "[R] Turn"
		if not target then
			local where = if #piece.mounts == 0 then "a window" elseif piece.mounts[1] == "wall" then "a wall" else "the ground or a wall"
			return `Aim at {where} to place {piece.name}`, turn
		elseif target.status == "blocked" or target.status == "collapse" then
			return target.reason or "That cannot go there", turn
		end
		return `[LMB] Place {piece.name}`, if target.reason then `{target.reason}` else turn
	end

	RunService.RenderStepped:Connect(function()
		local itemId, piece = heldPiece()
		if not itemId or not piece or not me.Character then
			clearGhost()
			return
		end
		target = Placement.aim(piece, camera.CFrame.Position, camera.CFrame.LookVector, rot, target)
		if not target then
			if ghost then
				ghost:PivotTo(CFrame.new(0, -500, 0))
			end
			return
		end
		ensureGhost(itemId, piece, target.mount, target.rot)
		if not ghost or not highlight then
			return
		end
		ghost:PivotTo(Placement.pivot(piece, target.gx, target.gy, target.gz, target.rot, target.mount))
		local col = if target.status == "ok" then COLOR_OK elseif target.status == "strain" then COLOR_STRAIN else COLOR_BAD
		highlight.FillColor = col
		highlight.OutlineColor = col
		frame.Color3 = col
	end)

	return self
end

return BuildPreview

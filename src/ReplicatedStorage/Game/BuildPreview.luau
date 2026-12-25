--!strict
-- Client 3D snap-grid building hologram: clones the real Blender piece at 1:1 scale,
-- snaps to the 4-stud grid, rotates in 90-degree increments (R), and color-codes structural support
-- (Green = grounded/solid, Amber = strained overhang, Red = blocked or will collapse).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameFolder = ReplicatedStorage:WaitForChild("Game")
local Items = require(GameFolder:WaitForChild("Items"))
local Building = require(GameFolder:WaitForChild("Building"))
local Sounds = require(GameFolder:WaitForChild("Sounds"))

local props = ReplicatedStorage:WaitForChild("Props")
local me = Players.LocalPlayer
local GRID = Building.GRID

local COLOR_OK = Color3.fromRGB(82, 214, 114)
local COLOR_STRAIN = Color3.fromRGB(238, 174, 46)
local COLOR_BAD = Color3.fromRGB(228, 54, 46)

local BuildPreview = {}

local function clientOccupied(gx: number, gy: number, gz: number): (boolean, Model?)
	local folder = workspace:FindFirstChild("PlayerBase")
	if not folder then
		return false, nil
	end
	for _, m in folder:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("BaseBlock") then
			local bx = m:GetAttribute("GX") :: number?
			local by = m:GetAttribute("GY") :: number?
			local bz = m:GetAttribute("GZ") :: number?
			local brot = (m:GetAttribute("Rot") or 0) :: number
			local pid = m:GetAttribute("Piece") :: string?
			local p = if pid then Building.PIECES[pid] else nil
			if bx and by and bz and p then
				local h = p.height or 1
				local w = p.width or 1
				local sx, sz = if brot % 2 == 1 then 0 else 1, if brot % 2 == 1 then 1 else 0
				for dy = 0, h - 1 do
					if gx == bx and gy == by + dy and gz == bz then
						return true, m
					end
					if w == 2 and gx == bx + sx and gy == by + dy and gz == bz + sz then
						return true, m
					end
				end
			end
		end
	end
	return false, nil
end

local function clientSupportStatus(gx: number, gy: number, gz: number, rot: number, piece: Building.Piece, ignore: { Instance }): string
	-- Check overlap with existing base blocks
	local h = piece.height or 1
	local w = piece.width or 1
	local sx, sz = if rot % 2 == 1 then 0 else 1, if rot % 2 == 1 then 1 else 0
	for dy = 0, h - 1 do
		if clientOccupied(gx, gy + dy, gz) then
			return "blocked"
		end
		if w == 2 and clientOccupied(gx + sx, gy + dy, gz + sz) then
			return "blocked"
		end
	end

	-- Ground check
	local pos = Building.gridToWorld(gx, gy, gz)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 1.2, 0), Vector3.new(0, -2.8, 0), params)
	if hit then
		return "ok"
	end

	-- Check supporting neighbors
	local bestSpan = 999
	local hasBelow, mBelow = clientOccupied(gx, gy - 1, gz)
	if hasBelow and mBelow then
		local pid = mBelow:GetAttribute("Piece") :: string?
		local p = if pid then Building.PIECES[pid] else nil
		if p and p.canSupport then
			bestSpan = math.min(bestSpan, (mBelow:GetAttribute("Span") or 0) :: number)
		end
	end
	for _, dir in { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } do
		local okN, mN = clientOccupied(gx + dir[1], gy + dir[2], gz + dir[3])
		if okN and mN then
			local pid = mN:GetAttribute("Piece") :: string?
			local p = if pid then Building.PIECES[pid] else nil
			if p and p.canSupport then
				local cand = ((mN:GetAttribute("Span") or 0) :: number) + 1
				if cand <= math.min(p.maxSpan, piece.maxSpan) then
					bestSpan = math.min(bestSpan, cand)
				end
			end
		end
	end
	if bestSpan > piece.maxSpan then
		return "collapse"
	elseif bestSpan >= math.max(1, piece.maxSpan - 1) then
		return "strain"
	end
	return "ok"
end

function BuildPreview.new(state: any, act: any)
	local camera = workspace.CurrentCamera :: Camera
	local self = {}

	local ghost: Model? = nil
	local highlight: Highlight? = nil
	local ghostItemId: string? = nil
	local rot = 0
	local hasTarget = false
	local curGX, curGY, curGZ = 0, 0, 0
	local curStatus = "blocked"
	local curPieceName = ""

	local function clearGhost()
		if ghost then
			ghost:Destroy()
		end
		ghost, highlight, ghostItemId = nil, nil, nil
		hasTarget = false
	end

	local function ensureGhost(itemId: string)
		if ghostItemId == itemId and ghost and ghost.Parent then
			return
		end
		clearGhost()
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
				-- Bottom-center pivot matches Building.cellCFrame
				d.PivotOffset = CFrame.new(0, -d.Size.Y / 2, 0)
				clone.PrimaryPart = d
			end
		end
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 0.55
		hl.OutlineTransparency = 0.1
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = clone
		hl.Parent = clone
		clone.Parent = workspace
		ghost, highlight, ghostItemId = clone, hl, itemId
	end

	local function heldPiece(): (string?, Building.Piece?)
		if state.lobby or state.menuOpen or state.adminOpen then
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
		if not piece or not hasTarget then
			return false
		end
		if curStatus == "blocked" or curStatus == "collapse" then
			act.say(if curStatus == "blocked" then "Space is occupied" else "No support — build underneath", Color3.fromRGB(228, 68, 56))
			Sounds.play("dry", camera, 0.75)
			return true
		end
		act.send("place", curGX, curGY, curGZ, rot)
		return true
	end

	function self.hint(): (string?, string?)
		if not self.active() then
			return nil, nil
		end
		if not hasTarget then
			return `Aim at ground or a wall to place {curPieceName}`, "[R] Rotate"
		end
		if curStatus == "blocked" then
			return `Blocked — cannot place {curPieceName}`, "[R] Rotate"
		elseif curStatus == "collapse" then
			return `NO SUPPORT — WILL COLLAPSE`, "Build a pillar or wall underneath"
		elseif curStatus == "strain" then
			return `[LMB] Place {curPieceName}  ·  [R] Rotate`, "Strained overhang — add support soon"
		end
		return `[LMB] Place {curPieceName}  ·  [R] Rotate`, "Stable support"
	end

	RunService.RenderStepped:Connect(function()
		local itemId, piece = heldPiece()
		if not itemId or not piece or not me.Character then
			clearGhost()
			return
		end
		curPieceName = piece.name
		ensureGhost(itemId)
		if not ghost or not highlight then
			return
		end

		local ignore: { Instance } = { me.Character, ghost }
		local vm = workspace:FindFirstChild("_Viewmodel")
		if vm then
			table.insert(ignore, vm)
		end
		local df = workspace:FindFirstChild("Drops")
		if df then
			table.insert(ignore, df)
		end
		local zf = workspace:FindFirstChild("Zombies")
		if zf then
			table.insert(ignore, zf)
		end

		local params = RaycastParams.new()
		params.FilterDescendantsInstances = ignore
		local hit = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * Building.REACH, params)
		if not hit then
			hasTarget = false
			ghost:PivotTo(CFrame.new(0, -500, 0))
			return
		end

		local gx, gy, gz = Building.snap(hit.Position, hit.Normal)
		curGX, curGY, curGZ = gx, gy, gz
		hasTarget = true

		-- Ground check ignore list also excludes PlayerBase so ground check checks real earth/world
		local groundIgnore = table.clone(ignore)
		local pb = workspace:FindFirstChild("PlayerBase")
		if pb then
			table.insert(groundIgnore, pb)
		end
		curStatus = clientSupportStatus(gx, gy, gz, rot, piece, groundIgnore)

		local cf = Building.cellCFrame(gx, gy, gz, rot)
		if (piece.width or 1) == 2 then
			cf *= CFrame.new(GRID * 0.5, 0, 0)
		end
		ghost:PivotTo(cf)

		local col = if curStatus == "ok" then COLOR_OK elseif curStatus == "strain" then COLOR_STRAIN else COLOR_BAD
		highlight.FillColor = col
		highlight.OutlineColor = col
	end)

	return self
end

return BuildPreview

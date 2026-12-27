--!strict
-- Where a building piece may stand. The client's ghost and the server ask this one module, so they give the same answer.
-- A block's place is three numbers in cells of 4 studs. They need not be whole: a base may start at any height or against
-- any wall, and its other blocks keep the same fractions. They are always multiples of 1/32, so adding 1 stays exact.
-- `mount` says how a piece sits. nil: it fills a grid cell (everything saved before mounts existed is this).
-- "edge": flat against one side of a cell. "floor": stands on what is under it. "wall": hangs on what is behind it.
-- Any other mount is an opening from Building.FIT, and the piece is stretched to that opening.
local Players = game:GetService("Players")
local Building = require(script.Parent:WaitForChild("Building"))

local Placement = {}

type Piece = Building.Piece
export type Rec = {
	model: Model, piece: Piece, mount: string?, gx: number, gy: number, gz: number, rot: number,
	lo: Vector3, hi: Vector3, -- what it really fills
	clo: Vector3, chi: Vector3, -- what counts as touching it
}
export type Target = { gx: number, gy: number, gz: number, rot: number, mount: string?, status: string, reason: string?, cost: number }
type Opening = { cf: CFrame, mount: string, host: Instance }

local GRID = Building.GRID
local UP = Vector3.yAxis
local SKIRT = 2 -- how far a block may reach down to uneven ground

local function q(studs: number): number
	return math.round(studs * 8) / 8
end
local function qv(v: Vector3): Vector3
	return Vector3.new(q(v.X), q(v.Y), q(v.Z))
end
Placement.SKIRT = SKIRT

-- Local +Z of a piece, its back, for each rotation.
local BACK = { [0] = Vector3.zAxis, Vector3.xAxis, -Vector3.zAxis, -Vector3.xAxis }
local function rotFor(back: Vector3): number
	return if math.abs(back.X) > math.abs(back.Z) then (if back.X > 0 then 1 else 3) else (if back.Z > 0 then 0 else 2)
end

function Placement.size(piece: Piece, mount: string?): Vector3
	local fit = mount and Building.FIT[mount]
	return if fit then Vector3.new(fit.w, fit.h, piece.size.Z) else piece.size
end

-- Where the model's bottom centre goes.
function Placement.pivot(piece: Piece, gx: number, gy: number, gz: number, rot: number, mount: string?): CFrame
	local cf = Building.cellCFrame(gx, gy, gz, rot)
	return if mount == nil and piece.width == 2 then cf * CFrame.new(GRID / 2, 0, 0) else cf
end

local function boxAt(cf: CFrame, size: Vector3): (Vector3, Vector3)
	local x, z = cf.RightVector * size.X / 2, cf.LookVector * size.Z / 2
	local half = Vector3.new(math.abs(x.X) + math.abs(z.X), 0, math.abs(x.Z) + math.abs(z.Z))
	return cf.Position - half, cf.Position + half + UP * size.Y
end

-- The space a piece really fills, then the space that counts as touching it: its whole cells when it has no mount.
function Placement.boxes(piece: Piece, gx: number, gy: number, gz: number, rot: number, mount: string?): (Vector3, Vector3, Vector3, Vector3)
	local cf = Placement.pivot(piece, gx, gy, gz, rot, mount)
	local lo, hi = boxAt(cf, Placement.size(piece, mount))
	if mount then
		return lo, hi, lo, hi
	end
	return lo, hi, boxAt(cf, Vector3.new(piece.width * GRID, piece.height * GRID, GRID))
end

-- EVERY PIECE THAT STANDS, by the 4-stud boxes of space it touches -----------------------------------------------------------------------
local recs: { [Instance]: Rec } = {}
local buckets: { [Vector3]: { [Rec]: boolean } } = {}

local function eachBucket(lo: Vector3, hi: Vector3, visit: (Vector3) -> ())
	for x = math.floor(lo.X / 4), math.floor(hi.X / 4) do
		for y = math.floor(lo.Y / 4), math.floor(hi.Y / 4) do
			for z = math.floor(lo.Z / 4), math.floor(hi.Z / 4) do
				visit(Vector3.new(x, y, z))
			end
		end
	end
end

function Placement.remove(model: Instance)
	local rec = recs[model]
	if rec then
		recs[model] = nil
		eachBucket(rec.clo:Min(rec.lo), rec.chi:Max(rec.hi), function(at)
			local list = buckets[at]
			if list then
				list[rec] = nil
				if next(list) == nil then
					buckets[at] = nil
				end
			end
		end)
	end
end

function Placement.add(model: Instance)
	local piece = Building.PIECES[model:GetAttribute("Piece") or ""]
	if not piece or not model:IsA("Model") then
		return
	end
	Placement.remove(model)
	local gx, gy, gz, rot = model:GetAttribute("GX") :: number, model:GetAttribute("GY") :: number, model:GetAttribute("GZ") :: number, model:GetAttribute("Rot") :: number
	local mount = model:GetAttribute("Mount") :: string?
	local lo, hi, clo, chi = Placement.boxes(piece, gx, gy, gz, rot, mount)
	local rec: Rec = { model = model, piece = piece, mount = mount, gx = gx, gy = gy, gz = gz, rot = rot, lo = lo, hi = hi, clo = clo, chi = chi }
	recs[model] = rec
	eachBucket(clo:Min(lo), chi:Max(hi), function(at)
		buckets[at] = buckets[at] or {}
		buckets[at][rec] = true
	end)
end

-- The client's list keeps itself. The server adds and removes by hand, because these signals come late.
function Placement.watch(folder: Instance)
	folder.ChildAdded:Connect(Placement.add)
	folder.ChildRemoved:Connect(Placement.remove)
	for _, model in folder:GetChildren() do
		Placement.add(model)
	end
end

function Placement.near(lo: Vector3, hi: Vector3): { [Rec]: boolean }
	local out = {}
	eachBucket(lo, hi, function(at)
		for rec in buckets[at] or {} do
			out[rec] = true
		end
	end)
	return out
end

function Placement.recOf(inst: Instance?): Rec?
	while inst and inst ~= workspace do
		if recs[inst] then
			return recs[inst]
		end
		inst = inst.Parent
	end
	return nil
end

-- How box a touches box b from a's side: "under" (b holds a up), "over", "side", "in", or nothing.
function Placement.touch(alo: Vector3, ahi: Vector3, blo: Vector3, bhi: Vector3): string?
	local over = ahi:Min(bhi) - alo:Max(blo) -- how deep they share each axis; about 0 when they only touch
	local x, y, z = over.X, over.Y, over.Z
	if x > 0.2 and z > 0.2 and math.abs(y) <= 0.2 then
		return if bhi.Y < ahi.Y then "under" else "over"
	elseif y > 0.2 and ((x > 0.2 and math.abs(z) <= 0.2) or (z > 0.2 and math.abs(x) <= 0.2)) then
		return "side"
	elseif x > 0.2 and y > 0.2 and z > 0.2 then
		return "in"
	end
	return nil
end

-- THE WORLD: ground, town and everybody in it -----------------------------------------------------------------------------------------------
local LOOSE = { "PlayerBase", "Drops", "Zombies", "Bandits", "Vehicles", "_Viewmodel", "_BuildPreview", "_PlacementProbe" }
local function without(names: { string }, people: boolean): { Instance }
	local list: { Instance } = {}
	for _, name in names do
		local found = workspace:FindFirstChild(name)
		if found then
			table.insert(list, found)
		end
	end
	if people then
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(list, player.Character)
			end
		end
	end
	return list
end

local worldParams = RaycastParams.new()
worldParams.RespectCanCollide = true
local freshAt = -1
-- Hits only what never moves. Its list of what to leave out is made again a few times a second.
local function worldRay(from: Vector3, along: Vector3): RaycastResult?
	local now = os.clock()
	if now - freshAt > 0.2 then
		freshAt = now
		worldParams.FilterDescendantsInstances = without(LOOSE, true)
	end
	return workspace:Raycast(from, along, worldParams)
end
Placement.worldRay = worldRay

-- How full Dig leaves the ground around a hole: its floor or ceiling, and its walls. Measured: this puts the surface on the edge of the cell.
Placement.LEVEL, Placement.UPRIGHT = 0.02, 0.12

-- Whether a point is inside solid ground, which a ray that starts there cannot tell.
local function inGround(at: Vector3): boolean
	local corner = Vector3.new(math.floor(at.X / 4), math.floor(at.Y / 4), math.floor(at.Z / 4)) * 4
	local mats, fills = workspace.Terrain:ReadVoxels(Region3.new(corner - Vector3.new(4, 0, 4), corner + Vector3.new(8, 4, 8)), 4)
	local fill = fills[2][1][2]
	if fill == 0 or mats[2][1][2] == Enum.Material.Water then
		return false
	elseif math.abs(fill - Placement.LEVEL) < 0.003 then
		return true
	elseif math.abs(fill - Placement.UPRIGHT) < 0.003 then -- a wall that Dig thinned: its surface is up to 1.4 behind the edge of the hole
		local x, z = at.X - corner.X, at.Z - corner.Z
		return not (fills[1][1][2] == 0 and x < 1.45 or fills[3][1][2] == 0 and x > 2.55 or fills[2][1][1] == 0 and z < 1.45 or fills[2][1][3] == 0 and z > 2.55)
	end
	return fill > 0.45
end
Placement.inGround = inGround

local probe: Part? = nil
-- The first solid thing inside a box that is not part of a base.
local function clash(lo: Vector3, hi: Vector3, people: boolean, spare: { Instance }?): BasePart?
	if not probe or not probe.Parent then
		local new = Instance.new("Part")
		new.Name = "_PlacementProbe"
		new.Anchored, new.CanCollide, new.CanTouch, new.CanQuery, new.Transparency = true, false, false, false, 1
		new.Parent = workspace
		probe = new
	end
	local box = probe :: Part
	box.Size = (hi - lo - Vector3.new(0.36, 0.36, 0.36)):Max(Vector3.new(0.1, 0.1, 0.1))
	box.CFrame = CFrame.new((lo + hi) / 2)
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	local skip = without(if people then { "PlayerBase", "Drops", "_Viewmodel", "_BuildPreview" } else LOOSE, not people)
	for _, thing in spare or {} do
		table.insert(skip, thing)
	end
	params.FilterDescendantsInstances = skip
	for _, part in workspace:GetPartsInPart(box, params) do
		if part ~= workspace.Terrain then
			return part
		end
	end
	return nil
end
Placement.clash = clash

local CORNERS = { Vector3.zero, Vector3.new(1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(-1, 0, -1) }
local function samples(lo: Vector3, hi: Vector3): { Vector3 }
	local mid, half = (lo + hi) / 2, (hi - lo) * 0.42
	local out = {}
	for i, corner in CORNERS do
		out[i] = Vector3.new(mid.X + corner.X * half.X, lo.Y, mid.Z + corner.Z * half.Z)
	end
	return out
end

-- Lowest and highest ground under a footprint, looked for from `from` down, how many of the five points found any, and
-- whether some of it is a floor or a pavement that nothing sinks into.
local function groundUnder(lo: Vector3, hi: Vector3, from: number, depth: number): (number, number, number, boolean)
	local low, high, found, built = math.huge, -math.huge, 0, false
	for _, at in samples(lo, hi) do
		local hit = worldRay(Vector3.new(at.X, from, at.Z), Vector3.new(0, -depth, 0))
		if hit then
			low, high, found = math.min(low, hit.Position.Y), math.max(high, hit.Position.Y), found + 1
			built = built or hit.Instance ~= workspace.Terrain
		end
	end
	return low, high, found, built
end

local function fills(piece: Piece, mount: string?): boolean -- carries weight and is not a stretched-in window filling
	return piece.canSupport and (mount == nil or mount == "edge")
end

-- Things on a hillside get a level pad of up to this height; on a block's top there is none.
local PAD = 3
local function padUnder(lo: Vector3, hi: Vector3): number
	for rec in Placement.near(lo - UP * 0.3, hi) do
		if fills(rec.piece, rec.mount) and math.abs(rec.hi.Y - lo.Y) <= 0.2 and rec.hi.X > lo.X + 0.1 and rec.lo.X < hi.X - 0.1 and rec.hi.Z > lo.Z + 0.1 and rec.lo.Z < hi.Z - 0.1 then
			return 0.4
		end
	end
	return PAD
end

-- Whether the world itself holds a piece up, and how far the ground is below its lowest corner.
function Placement.grounded(piece: Piece, gx: number, gy: number, gz: number, rot: number, mount: string?): (boolean, number)
	local lo, hi, clo, chi = Placement.boxes(piece, gx, gy, gz, rot, mount)
	if mount and Building.FIT[mount] and mount ~= "frame" then
		return Placement.hostOf(piece, gx, gy, gz, rot, mount) ~= nil, 0
	end
	local reach = if fills(piece, mount) then SKIRT + 0.1 elseif mount == "floor" then padUnder(clo, chi) elseif mount then 0.4 else 1.6
	local deepest, found = 0, 0
	for _, at in samples(clo, chi) do
		local top = clo.Y + (if mount == "floor" then 1.4 else math.min(3.9, chi.Y - clo.Y - 0.1))
		local hit = worldRay(Vector3.new(at.X, top, at.Z), Vector3.new(0, clo.Y - reach - top, 0))
		if hit and (mount ~= "floor" or hit.Instance == workspace.Terrain or clo.Y - hit.Position.Y <= 0.4) then
			found += 1
			deepest = math.max(deepest, clo.Y - hit.Position.Y)
		elseif inGround(at - UP * 0.6) then
			found += 1
		else
			deepest = math.max(deepest, reach)
		end
	end
	if mount == "wall" or piece.id == "ladder" then
		local back = BACK[rot]
		local mid = (lo + hi) / 2
		local half = Placement.size(piece, mount).Z / 2
		if inGround(mid + back * (half + 1.6)) or worldRay(mid, back * (half + 0.5)) then
			return true, 0
		end
		return piece.id == "ladder" and found > 0, 0
	end
	return if mount == "floor" then found == 5 else found > 0, deepest
end

-- OPENINGS: the windows and doorways of the town's walls, as blender/models/buildings.py cuts them. A wall's outside is its local +Z --------
local function doorway(mount: string, y: number)
	return { { mount = mount, x = 0, y = y, out = 0, into = 0 } }
end
local window = { { mount = "window", x = 0, y = 3.3, out = 0.95, into = -0.86 } }
local shopfront = {}
for _, x in { -3.2, 0, 3.2 } do
	for _, y in { 1.8, 5.4 } do
		table.insert(shopfront, { mount = "shop", x = x, y = y, out = 0.84, into = -0.62 })
	end
end
local OPENINGS: { [string]: { { mount: string, x: number, y: number, out: number, into: number } } } = {
	HouseWallWindow = window, HouseWallWindowB = window, ShopWallWindow = shopfront,
	HouseWallDoor = doorway("house", 0.05), HouseInnerWall = doorway("house", 0.05), ShopWallDoor = doorway("store", 0.25),
}

local function wants(piece: Piece, mount: string): boolean
	return table.find(piece.fits or {}, mount) ~= nil
end

-- Both faces of every opening near a point that this kind of piece goes into; with no piece, of every one in town walls.
local function openings(piece: Piece?, at: Vector3, reach: number): { Opening }
	local out: { Opening } = {}
	local seen: { [Instance]: boolean } = {}
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = without(LOOSE, true)
	for _, part in workspace:GetPartBoundsInRadius(at, reach, params) do
		local wall = part:FindFirstAncestorOfClass("Model")
		local cuts = wall and OPENINGS[wall.Name]
		if wall and cuts and not seen[wall] then
			seen[wall] = true
			local cf = wall:GetPivot()
			for _, cut in cuts do
				if not piece or wants(piece, cut.mount) then
					table.insert(out, { cf = cf * CFrame.new(cut.x, cut.y, cut.out), mount = cut.mount, host = wall })
					table.insert(out, { cf = cf * CFrame.new(cut.x, cut.y, cut.into) * CFrame.Angles(0, math.pi, 0), mount = cut.mount, host = wall })
				end
			end
		end
	end
	if piece and wants(piece, "frame") then
		local far = Vector3.new(reach, reach, reach)
		for rec in Placement.near(at - far, at + far) do
			if rec.piece.frame then
				local cf = Building.cellCFrame(rec.gx, rec.gy, rec.gz, rec.rot)
				for turn = 0, 1 do
					local face = cf * CFrame.Angles(0, turn * math.pi, 0) * CFrame.new(0, Building.SILL, GRID / 2 - piece.size.Z / 2)
					table.insert(out, { cf = face, mount = "frame", host = rec.model })
				end
			end
		end
	end
	return out
end

-- An opening's place and turn, on the same 1/8 stud steps as everything else.
local function openingAt(open: Opening): (Vector3, number)
	return qv(open.cf.Position), rotFor(-open.cf.LookVector)
end

-- The wall whose opening is exactly here, or nothing.
function Placement.hostOf(piece: Piece, gx: number, gy: number, gz: number, rot: number, mount: string): Instance?
	local at = Building.gridToWorld(gx, gy, gz)
	for _, open in openings(piece, at + UP * 2, 7) do
		local p, r = openingAt(open)
		if open.mount == mount and r == rot and (p - at).Magnitude < 0.3 then
			return open.host
		end
	end
	return nil
end

-- THE RULES -----------------------------------------------------------------------------------------------------------------------------------

-- "ok" | "strain" | "blocked" | "collapse", why, and how many blocks out from solid ground it would hang.
function Placement.check(piece: Piece, gx: number, gy: number, gz: number, rot: number, mount: string?): (string, string?, number)
	local fit = mount ~= nil and Building.FIT[mount] ~= nil
	if fit and not wants(piece, mount :: string) or not fit and mount ~= nil and table.find(piece.mounts, mount) == nil or mount == nil and table.find(piece.mounts, "cell") == nil then
		return "blocked", "That does not go there", 99
	end
	local host: Instance? = nil
	if fit then
		host = Placement.hostOf(piece, gx, gy, gz, rot, mount :: string)
		if not host then
			return "blocked", "That does not fit there", 99
		end
	end
	local lo, hi, clo, chi = Placement.boxes(piece, gx, gy, gz, rot, mount)
	local reach = Vector3.new(0.3, 0.3, 0.3)
	local around = Placement.near(clo - reach, chi + reach)

	for rec in around do
		local over = hi:Min(rec.hi) - lo:Max(rec.lo)
		if rec.model ~= host and over.X > 0.12 and over.Y > 0.12 and over.Z > 0.12 then
			-- two walls may share the post where they meet
			local corner = mount == "edge" and rec.mount == "edge" and rot % 2 ~= rec.rot % 2 and over.X <= 1.05 and over.Z <= 1.05
			if not corner then
				return "blocked", `{rec.piece.name} is in the way`, 99
			end
		end
	end
	local spare: { Instance }? = nil
	if host and host:IsA("Model") and not recs[host] then
		spare = { host }
		for _, part in workspace:GetPartBoundsInBox(CFrame.new((lo + hi) / 2), hi - lo) do -- the old door, if it hangs open
			local leaf = part:FindFirstAncestorOfClass("Model")
			if leaf and (leaf.Name == "FrontDoor" or leaf.Name == "ShopMetalDoor") and math.abs(leaf:GetPivot().LookVector:Dot(host:GetPivot().LookVector)) < 0.7 or leaf and leaf.Name == "Porch" then
				table.insert(spare, leaf)
			end
		end
	end
	local under = not host and worldRay(Vector3.new((lo.X + hi.X) / 2, lo.Y + 1, (lo.Z + hi.Z) / 2), Vector3.new(0, -2, 0))
	if under and under.Instance ~= workspace.Terrain and under.Instance.Size.Y < 2 then -- the boards of a broken floor stick up
		spare = { under.Instance }
	end
	-- warped floorboards and thresholds do not count
	local thing = clash(lo + UP * 0.35, hi, not (piece.trap or piece.isBedroll), spare)
	if thing then
		local model = thing:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			return "blocked", if model == (Players.LocalPlayer and Players.LocalPlayer.Character) then "You are standing there" else "Somebody is standing there", 99
		elseif model and model:GetAttribute("Vehicle") then
			return "blocked", "A vehicle is in the way", 99
		end
		local name = if model and model:IsDescendantOf(workspace) and model.Name ~= "Workspace" then model.Name:gsub("(%l)([%u%d])", "%1 %2") else "Something"
		return "blocked", `{name} is in the way`, 99
	end

	if host and not recs[host] then
		return "ok", nil, 0
	end
	if mount == "wall" then
		local mid = (lo + hi) / 2
		for _, open in openings(nil, mid, 1.5) do
			local fitting, p = Building.FIT[open.mount], open.cf:PointToObjectSpace(mid)
			if math.abs(p.X) < fitting.w / 2 and p.Y > 0 and p.Y < fitting.h then
				return "blocked", "Needs solid wall behind it", 99
			end
		end
	end
	if inGround((lo + hi) / 2) then
		return "blocked", "Ground is in the way. Dig it out first", 99
	end
	-- what stands on a floor needs floor under all of it
	if mount == "floor" or piece.door and not fit then
		local pad = if mount == "floor" then padUnder(clo, chi) else 0.4
		for i, at in samples(lo, hi) do
			local held = false
			for rec in around do
				if fills(rec.piece, rec.mount) and not rec.piece.slope and math.abs(rec.hi.Y - lo.Y) <= 0.2 and at.X >= rec.lo.X - 0.05 and at.X <= rec.hi.X + 0.05 and at.Z >= rec.lo.Z - 0.05 and at.Z <= rec.hi.Z + 0.05 then
					held = true
					break
				end
			end
			if not held then
				local hit = worldRay(at + UP * 1.4, Vector3.new(0, -1.4 - pad, 0))
				held = hit ~= nil and (hit.Instance == workspace.Terrain or hit.Position.Y >= at.Y - 0.4) or inGround(at - UP * 0.6)
			end
			if not held then
				return "collapse", if i == 1 then "Needs a floor under it" else "Needs flat floor under all of it", 99
			end
		end
	end
	if Placement.grounded(piece, gx, gy, gz, rot, mount) then
		return "ok", nil, 0
	end
	local best = 99
	for rec in around do
		local stacked = piece.climbable and rec.piece.climbable
		if fills(rec.piece, rec.mount) or stacked then
			local how = Placement.touch(clo, chi, rec.clo, rec.chi)
			local span = (rec.model:GetAttribute("Span") or 0) :: number
			if how == "under" or stacked and how == "over" then
				best = math.min(best, span)
			elseif (how == "side" or how == "in") and span + 1 <= math.min(rec.piece.maxSpan, piece.maxSpan) then
				best = math.min(best, span + 1)
			end
		end
	end
	if best > piece.maxSpan then
		return "collapse", if mount == "wall" then "Needs a wall behind it" else "Nothing holds it up. Build under it first", best
	elseif best >= math.max(1, piece.maxSpan - 1) and piece.maxSpan > 2 then
		return "strain", "Far from solid ground", best
	end
	return "ok", nil, best
end

-- AIMING: from where somebody looks to the nearest place the piece can go -------------------------------------------------------------------
local AXES = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis }
local SIDES = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
local function mainAxis(v: Vector3, list: { Vector3 }): Vector3
	local best, most = list[1], -math.huge
	for _, axis in list do
		local d = axis:Dot(v)
		if d > most then
			best, most = axis, d
		end
	end
	return best
end

-- The bottom centre, in studs, of the cell a standing piece belongs to, or nothing for things that are not on a grid.
local function cellOf(rec: Rec): Vector3?
	local at = Building.gridToWorld(rec.gx, rec.gy, rec.gz)
	if rec.mount == nil then
		return at
	elseif rec.mount == "edge" then
		return at - BACK[rec.rot] * (GRID / 2 - rec.piece.size.Z / 2)
	end
	return nil
end

-- The cell of the nearest base within a few steps, whose grid a new piece should keep.
local function gridNear(at: Vector3): Vector3?
	local far = Vector3.new(7, 9, 7)
	local best, bestD = nil, math.huge
	for rec in Placement.near(at - far, at + far) do
		local cell = fills(rec.piece, rec.mount) and cellOf(rec)
		if cell then
			local d = (at:Min(rec.chi):Max(rec.clo) - at).Magnitude
			if d < bestD then
				best, bestD = cell, d
			end
		end
	end
	return best
end

local function onGrid(value: number, from: number): number
	return from + math.round((value - from) / GRID) * GRID
end

-- Where the ghost was a frame ago. It stays there until the look is clearly past the edge of its spot, so it never trembles.
local was: Vector3? = nil
local function stays(p: Vector3, step: number): Vector3?
	local far = step * 0.5 + 0.25
	return if was and math.abs(was.X - p.X) <= far and math.abs(was.Z - p.Z) <= far then was else nil
end

-- Pushes a footprint out of the town's walls, and up against one that is within `pull`.
local function offWalls(at: Vector3, half: Vector3, pull: number): Vector3
	for _, axis in { Vector3.xAxis, Vector3.zAxis } do
		local reach = math.abs(axis:Dot(half))
		local across = Vector3.new(axis.Z, 0, axis.X)
		local width = math.abs(across:Dot(half)) * 0.9
		local shift: number? = nil
		for sign = -1, 1, 2 do
			local gap = math.huge -- to whatever sticks out most: a sill, a plinth, a plank
			for up = 0, 2 do
				for side = -1, 1 do
					local hit = worldRay(at + UP * (0.4 + up * 1.6) + across * side * width, axis * sign * (reach + pull))
					if hit and hit.Instance ~= workspace.Terrain and math.max(hit.Instance.Size.X, hit.Instance.Size.Z) > 5 and math.abs(hit.Normal:Dot(axis)) > 0.7 then -- not a dustbin
						gap = math.min(gap, hit.Distance - reach)
					end
				end
			end
			if gap < math.huge and (gap < 0 or shift == nil) then
				shift = sign * math.floor(gap * 8 + 0.01) / 8 -- rounded away from the wall
				if gap < 0 then
					break
				end
			end
		end
		at += axis * (shift or 0)
	end
	return at
end

-- The floor of a dug cell, exactly: Dig leaves next to nothing of the ground right under a hole.
local function dugFloor(p: Vector3): number?
	local corner = Vector3.new(math.floor(p.X / 4), math.floor((p.Y + 1) / 4) - 1, math.floor(p.Z / 4)) * 4
	local _, fill = workspace.Terrain:ReadVoxels(Region3.new(corner, corner + Vector3.new(4, 8, 4)), 4)
	return if math.abs(fill[1][1][1] - Placement.LEVEL) < 0.003 and fill[1][2][1] == 0 then corner.Y + 4 else nil
end

-- The bottom centre of the cell to use at a point on the ground.
local function groundCell(p: Vector3, exact: boolean): Vector3
	local grid = gridNear(p)
	local x, z
	if grid then
		x, z = onGrid(p.X, grid.X), onGrid(p.Z, grid.Z)
	else
		x, z = onGrid(p.X, 2), onGrid(p.Z, 2) -- the cells that terrain is made of
		local at = offWalls(Vector3.new(x, p.Y, z), Vector3.new(2, 0, 2), 1.9)
		x, z = q(at.X), q(at.Z)
	end
	local kept = stays(p, GRID)
	if kept then
		x, z = kept.X, kept.Z
	end
	local half = Vector3.new(2, 0, 2)
	local low, high, found, built = groundUnder(Vector3.new(x, p.Y, z) - half, Vector3.new(x, p.Y, z) + half, p.Y + 2.5, 9)
	if found == 0 then
		low, high = p.Y, p.Y
	end
	low = math.max(low, high - if built then 0.2 else SKIRT)
	if grid and not exact then
		return Vector3.new(x, grid.Y + math.floor((low + SKIRT * 0.8 - grid.Y) / GRID) * GRID, z)
	elseif grid and math.abs(onGrid(low, grid.Y) - low) < 0.35 then
		return Vector3.new(x, onGrid(low, grid.Y), z)
	end
	return Vector3.new(x, not grid and dugFloor(Vector3.new(x, p.Y, z)) or math.floor(low * 8 + 0.05) / 8, z)
end

local function solidAt(at: Vector3): boolean
	for rec in Placement.near(at, at) do
		if fills(rec.piece, rec.mount) and at.X >= rec.lo.X and at.X <= rec.hi.X and at.Y >= rec.lo.Y and at.Y <= rec.hi.Y and at.Z >= rec.lo.Z and at.Z <= rec.hi.Z then
			return true
		end
	end
	return false
end

-- The cell of the first gap between two blocks that is looked through, down on whatever it stands on.
local function gapAlong(eye: Vector3, look: Vector3, reach: number): Vector3?
	for step = 1.5, reach, 0.75 do
		local p = eye + look * step
		local grid = gridNear(p)
		if grid then
			local cell = Vector3.new(onGrid(p.X, grid.X), grid.Y + math.floor((p.Y - grid.Y) / GRID) * GRID, onGrid(p.Z, grid.Z))
			local mid = cell + UP * 2
			local x = solidAt(mid + Vector3.xAxis * 2.3) and solidAt(mid - Vector3.xAxis * 2.3)
			local z = solidAt(mid + Vector3.zAxis * 2.3) and solidAt(mid - Vector3.zAxis * 2.3)
			if x ~= z and not solidAt(mid) then
				for _ = 1, 3 do
					if solidAt(cell - UP * 0.5) or Placement.inGround(cell - UP * 0.5) then
						return cell
					end
					cell -= UP * GRID
				end
				return nil
			end
		end
	end
	return nil
end

-- `turn` is how often R was pressed. `last` is the target of the frame before: it is kept until another is clearly nearer.
function Placement.aim(piece: Piece, eye: Vector3, look: Vector3, turn: number, last: Target?): Target?
	local list: { Target } = {}
	was = if last and last.mount ~= "wall" and last.mount ~= "edge" and (last.status == "ok" or last.status == "strain") then Vector3.new(last.gx, last.gy, last.gz) * GRID else nil
	local function offer(at: Vector3, rot: number, mount: string?, cost: number)
		at = qv(at) / GRID
		table.insert(list, { gx = at.X, gy = at.Y, gz = at.Z, rot = rot % 4, mount = mount, status = "", cost = cost })
	end
	local ray = look.Unit * Building.REACH
	if piece.frame and math.abs(look.X) > math.abs(look.Z) then -- a window looks the way its builder does
		turn += 1
	end

	-- what is looked at, seeing past things nothing can be fixed to
	local params = RaycastParams.new()
	local skip = without({ "Drops", "Zombies", "Bandits", "Vehicles", "_Viewmodel", "_BuildPreview", "_PlacementProbe" }, true)
	local hit, rec
	for _ = 1, 8 do
		params.FilterDescendantsInstances = skip
		hit = workspace:Raycast(eye, ray, params)
		rec = hit and Placement.recOf(hit.Instance)
		if not hit or not (rec and not fills(rec.piece, rec.mount) and not (piece.climbable and rec.piece.climbable)) and (hit.Instance.CanCollide or rec) then
			break
		end
		table.insert(skip, if rec then rec.model else hit.Instance)
	end

	local mounts = piece.mounts
	local size = piece.size
	-- 1. a window or doorway that is looked through
	if piece.fits then
		for _, open in openings(piece, eye + look * math.min(if hit then hit.Distance else 20, 12), 14) do
			local fit = Building.FIT[open.mount]
			local from, along = open.cf:PointToObjectSpace(eye), open.cf:VectorToObjectSpace(ray)
			if from.Z > 0 and along.Z < 0 then
				local t = -from.Z / along.Z
				local p = from + along * t
				if t <= 1 and math.abs(p.X) < fit.w / 2 + 0.4 and p.Y > -0.4 and p.Y < fit.h + 0.4 and (not hit or t * Building.REACH < hit.Distance + 1.6 or hit.Instance:IsDescendantOf(open.host)) then
					local at, rot = openingAt(open)
					offer(at, rot, open.mount, -10 + p.Magnitude * 0.1)
				end
			end
		end
	end
	local gap = table.find(mounts, "edge") and not piece.climbable and (not hit or piece.door and not rec) and gapAlong(eye, look.Unit, if hit then hit.Distance else Building.REACH)
	if not hit and not gap then
		if #list == 0 then
			return nil
		end
	else
		local p, n = if gap then gap else hit.Position, if gap then UP else hit.Normal
		if gap then
			rec = nil
		end
		local cell = rec and cellOf(rec)
		if rec and cell then
			local mid = (rec.lo + rec.hi) / 2
			n = mainAxis((p - mid) / (rec.hi - rec.lo), AXES) -- the face of its box, whatever the model's own shape says
		end
		local level = n.Y > 0.6
		local side = mainAxis(Vector3.new(n.X, 0, n.Z), SIDES)
		local want = p + (if rec and cell then n else (if level then UP else side)) * 1.9

		if table.find(mounts, "cell") then
			if rec and cell then
				for _, axis in AXES do
					local at = cell + axis * GRID
					offer(at, turn, nil, (at + UP * 2 - want).Magnitude)
				end
				if rec.mount == "edge" then
					offer(cell, turn, nil, (cell + UP * 2 - want).Magnitude)
				end
			else
				local at = groundCell(if level then p else p + side * 2.05, false)
				offer(at, turn, nil, 0)
				offer(at + UP * GRID, turn, nil, 1.5)
				if not gridNear(at) then -- a base's first block may dodge what stands around
					for _, step in { 1, 2 } do
						for _, axis in SIDES do
							offer(at + axis * step, turn, nil, step)
						end
					end
				end
			end
		end

		if table.find(mounts, "edge") then
			local inset = GRID / 2 - size.Z / 2
			local function edge(at: Vector3, back: Vector3, cost: number)
				offer(at + back * inset, rotFor(back), "edge", cost)
			end
			-- standing on something: the side of the cell nearest to where one looks, or across a gap between two blocks
			local function standing(at: Vector3)
				local mid = at + UP * 2
				local acrossX = solidAt(mid + Vector3.xAxis * 2.3) and solidAt(mid - Vector3.xAxis * 2.3)
				local acrossZ = solidAt(mid + Vector3.zAxis * 2.3) and solidAt(mid - Vector3.zAxis * 2.3)
				for i, back in SIDES do
					local cost = if acrossX ~= acrossZ or piece.door
						then (at + back * 2 - Vector3.new(eye.X, at.Y, eye.Z)).Magnitude * 0.2 + (if (acrossX and i <= 2) or (acrossZ and i > 2) then 6 else 0)
						else 2 - (p - at):Dot(back)
					local turned = BACK[(rotFor(back) + turn * (if acrossX ~= acrossZ then 2 else 1)) % 4]
					edge(at, turned, cost)
				end
			end
			if rec and cell and rec.mount == "edge" then
				local back = BACK[rec.rot]
				local along = Vector3.new(math.abs(back.Z), 0, math.abs(back.X))
				for _, step in { UP, -UP, along, -along } do
					local at = cell + step * GRID
					edge(at, back, (at + back * 2 + UP * 2 - p).Magnitude)
				end
				if n == UP then
					standing(cell + UP * rec.piece.height * GRID)
				end
			elseif rec and cell and not level and n.Y > -0.6 then
				local at = cell + side * GRID
				if turn % 4 == 0 and not piece.climbable and (piece.door or solidAt(at + UP * 2 + side * 2.3)) then
					standing(at)
				else
					edge(at, BACK[(rotFor(-side) + turn) % 4], 0)
				end
			elseif rec and cell and level then
				standing(cell + UP * GRID)
			elseif gap then
				standing(gap)
			elseif level then
				standing(groundCell(p, not piece.canSupport))
			else -- against a wall of the town, or of a tunnel, counted up from its foot
				local at = p + side * GRID / 2
				local grid = gridNear(p)
				local foot = worldRay(at + UP * 0.5, Vector3.new(0, -40, 0))
				local dug = dugFloor(if foot then foot.Position else p)
				local floor = dug or (if foot then foot.Position.Y else p.Y - 2)
				local u = Vector3.new(math.abs(side.Z), 0, math.abs(side.X))
				local along = at:Dot(u)
				at += u * ((if grid then onGrid(along, grid:Dot(u)) else math.round(along)) - along)
				if dug and not grid then
					at = Vector3.new(onGrid(p.X + side.X, 2), 0, onGrid(p.Z + side.Z, 2)) -- the dug cell itself, however rough its wall
				end
				at = Vector3.new(at.X, floor + math.max(0, math.floor((p.Y - floor) / GRID)) * GRID, at.Z)
				edge(at, BACK[(rotFor(-side) + (if piece.climbable then 0 else turn)) % 4], 0)
			end
		end

		if table.find(mounts, "wall") and not level and n.Y > -0.6 then
			local at
			if rec and cell then
				at = Vector3.new(cell.X, rec.lo.Y + (GRID - size.Y) / 2, cell.Z)
				local face = if side.X + side.Z > 0 then rec.hi else rec.lo
				at += side * ((face - at):Dot(side) + size.Z / 2)
			else
				at = p + side * (size.Z / 2) - UP * size.Y / 2
				local u = Vector3.new(math.abs(side.Z), 0, math.abs(side.X))
				at += u * (math.round(at:Dot(u) * 2) / 2 - at:Dot(u))
			end
			offer(at, rotFor(-side), "wall", -1)
		end

		if table.find(mounts, "floor") then
			if not level then -- at the foot of the wall one looks at
				params.FilterDescendantsInstances = skip
				local out = if turn % 2 == 0 then size.Z / 2 else size.X / 2
				local foot = workspace:Raycast(p + side * (out + 0.05), Vector3.new(0, -12, 0), params)
				rec = foot and Placement.recOf(foot.Instance)
				cell = rec and cellOf(rec :: Rec)
				if foot then
					p = foot.Position
				end
				level = foot ~= nil and foot.Normal.Y > 0.6
			end
			if level then
				local cf = CFrame.Angles(0, math.rad(turn % 4 * 90), 0)
				local right = Vector3.new(math.abs(cf.RightVector.X), 0, math.abs(cf.RightVector.Z))
				local half = right * size.X / 2 + Vector3.new(right.Z, 0, right.X) * size.Z / 2
				local grid = if rec and cell then cell else gridNear(p)
				local at
				if grid then
					at = Vector3.new(onGrid(p.X, grid.X), p.Y, onGrid(p.Z, grid.Z))
					if size.X > 4.5 then -- over two cells: this one, and the one on the side that is looked at
						at += right * (if (p - at):Dot(right) >= 0 then 2 else -2)
					end
				else
					at = Vector3.new(math.round(p.X), p.Y, math.round(p.Z))
				end
				local kept = size.X <= 4.5 and stays(p, if grid then GRID else 1)
				if kept then
					at = Vector3.new(kept.X, p.Y, kept.Z)
				end
				if rec and cell then
					at = Vector3.new(at.X, rec.hi.Y, at.Z)
				else
					at = offWalls(at, half, 0.6)
					local low, high, found = groundUnder(at - half, at + half, p.Y + 2, 6)
					if found > 0 then
						at = Vector3.new(at.X, math.floor(math.max(low, high - 0.5) * 8 + 0.05) / 8, at.Z)
					end
				end
				offer(at, turn, "floor", 0)
				if grid then -- or a little aside, where a thin wall or a neighbour takes some of the cell
					for _, step in { 0.5, 1 } do
						for _, axis in SIDES do
							offer(at + axis * step, turn, "floor", step)
						end
					end
					if size.X > 4.5 then
						for sign = -1, 1, 2 do
							offer(at + right * 4 * sign, turn, "floor", 2 + (at + right * 4 * sign - p).Magnitude * 0.1)
						end
					end
				end
			end
		end
	end

	-- the nearest that works; the one of the frame before wins unless another is clearly nearer
	if last then
		for _, target in list do
			if target.gx == last.gx and target.gy == last.gy and target.gz == last.gz and target.rot == last.rot and target.mount == last.mount then
				target.cost -= 0.45
			end
		end
	end
	table.sort(list, function(a, b)
		return a.cost < b.cost
	end)
	local first = list[1]
	for i, target in list do
		if target.cost > first.cost + 2.6 or i > 10 then
			break
		end
		local status, why = Placement.check(piece, target.gx, target.gy, target.gz, target.rot, target.mount)
		target.status, target.reason = status, why
		if status == "ok" or status == "strain" then
			return target
		end
	end
	return first
end

-- Stretches a model that stands at its own size to the opening it goes into.
function Placement.stretch(model: Model, piece: Piece, mount: string?, rot: number)
	local fit = mount and Building.FIT[mount]
	-- walls that meet at a corner would fight over the same outer face, so every other one is a hair narrower
	local by = if fit then Vector3.new(fit.w / piece.size.X, fit.h / piece.size.Y, 1) elseif mount == "edge" and rot % 2 == 1 then Vector3.new(0.995, 1, 1) else nil
	if not by then
		return
	end
	local pivot = model:GetPivot()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local at = pivot:ToObjectSpace(part.CFrame)
			local turned = at.Rotation:VectorToObjectSpace(by)
			local offset = part.PivotOffset
			part.Size *= Vector3.new(math.abs(turned.X), math.abs(turned.Y), math.abs(turned.Z))
			part.CFrame = pivot * (at.Rotation + at.Position * by)
			part.PivotOffset = offset.Rotation + offset.Position * Vector3.new(math.abs(turned.X), math.abs(turned.Y), math.abs(turned.Z))
		end
	end
end

return Placement

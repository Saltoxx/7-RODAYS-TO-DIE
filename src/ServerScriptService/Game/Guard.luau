--!strict
-- Notices a body that covers more ground than it could have walked, climbed or fallen, and puts it back. It never kicks:
-- what a body may move builds up while it moves less, so a lag spike that arrives all at once is still allowed.
local Guard = {}

local SPARE = 5 -- seconds of walking that can be saved up for a lag spike
local GRACE = 1.5 -- seconds without a check after getting up from a seat

type Track = { root: BasePart, at: Vector3, far: number, up: number, last: number, free: number }
local tracks: { [Player]: Track } = {}

-- The server moves a body itself through here, so that the move is not mistaken for a cheat.
function Guard.move(player: Player, character: Model, to: CFrame)
	character:PivotTo(to)
	tracks[player] = nil
end

function Guard.forget(player: Player)
	tracks[player] = nil
end

-- True if the body was put back.
function Guard.step(player: Player, character: Model, root: BasePart, humanoid: Humanoid, carried: boolean): boolean
	local now, at = os.clock(), root.Position
	local pace, climb = humanoid.WalkSpeed * 1.25 + 2, humanoid.WalkSpeed + 12
	local t = tracks[player]
	if not t or t.root ~= root or now - t.last > 3 then -- new body, or back from the menu
		tracks[player] = { root = root, at = at, far = pace * SPARE, up = climb * SPARE, last = now, free = now + GRACE }
		return false
	end
	local dt = now - t.last
	t.last = now
	if carried or humanoid.SeatPart then
		t.at, t.free = at, now + GRACE
		return false
	elseif now < t.free then
		t.at = at
		return false
	end
	local gone = at - t.at
	t.far = math.min(pace * SPARE, t.far + pace * dt) - math.max(0, (gone * Vector3.new(1, 0, 1)).Magnitude - math.max(0, -gone.Y)) -- a slide down a slope is as fast as the fall
	t.up = math.min(climb * SPARE, t.up + climb * dt) - math.max(0, gone.Y)
	if t.far >= 0 and t.up >= 0 then
		t.at = at
		return false
	end
	character:PivotTo(root.CFrame.Rotation + t.at)
	root.AssemblyLinearVelocity = Vector3.zero
	t.far, t.up = 0, climb
	return true
end

return Guard

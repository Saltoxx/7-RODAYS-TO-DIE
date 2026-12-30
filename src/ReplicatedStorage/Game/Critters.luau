--!strict
-- Swings the legs of every animal nearby and beats the vultures' wings. Only for the eye, so each player's own game does it.
local NEAR = 260
local GAIT = { deer = 0.7, boar = 1.1, rabbit = 0.9, zombiedog = 0.8, zombiebear = 0.45 } -- radians of stride per stud walked
local SWING = { LegFL = 1, LegBR = 1, LegFR = -1, LegBL = -1 } -- a trot: opposite corners together
local HOP = { LegFL = 1, LegFR = 1, LegBL = -1, LegBR = -1 }
local walked: { [Instance]: number } = {}

return function(folder: Instance, eye: Vector3, dt: number)
	for model in walked do
		if not model.Parent then
			walked[model] = nil
		end
	end
	for _, model in folder:GetChildren() do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local kind = model:GetAttribute("Wildlife") :: string
		if not root or not model:GetAttribute("Modelled") or model:GetAttribute("Dead") or (root.Position - eye).Magnitude > NEAR then
			continue
		end
		if kind == "vulture" then
			local beat = math.sin(os.clock() * 7) * 0.55 + 0.1
			for name, side in { WingL = 1, WingR = -1 } do
				local motor = root:FindFirstChild(name) :: Motor6D?
				if motor then
					motor.Transform = CFrame.Angles(0, 0, side * beat)
				end
			end
			continue
		end
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local at = ((walked[model] or 0) + speed * dt * (GAIT[kind] or 0.8)) % (2 * math.pi)
		walked[model] = at
		local reach = math.min(0.65, speed * 0.05)
		for name, side in if kind == "rabbit" then HOP else SWING do
			local motor = root:FindFirstChild(name) :: Motor6D?
			if motor then
				motor.Transform = CFrame.Angles(math.sin(at) * side * reach, 0, 0)
			end
		end
	end
end

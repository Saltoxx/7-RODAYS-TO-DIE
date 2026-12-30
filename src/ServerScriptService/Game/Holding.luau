--!strict
-- Puts a thing in a character's hands: the model is welded to the root, each client moves the weld, and IK brings the arms to it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Items = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Items"))
local Registry = require(ReplicatedStorage:WaitForChild("Cosmetics"):WaitForChild("Registry"))
local World = require(script.Parent.World)

local Holding = {}

-- With no id, the hands are emptied.
function Holding.set(character: Model, id: string?)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid then
		return
	end
	local old = character:FindFirstChild("Held")
	if old then
		old:Destroy()
	end
	for _, name in { "HoldRight", "HoldLeft" } do
		local ik = humanoid:FindFirstChild(name)
		if ik then
			ik:Destroy()
		end
	end
	local item = id and Items.ALL[id]
	local twist = math.rad(item and item.twist or 0)
	for _, joint in { { "UpperTorso", "Waist", -twist }, { "Head", "Neck", twist } } :: { { any } } do -- the head keeps looking ahead
		local limb = character:FindFirstChild(joint[1])
		local motor = limb and limb:FindFirstChild(joint[2]) :: Motor6D?
		if motor then
			motor.C0 = CFrame.new(motor.C0.Position) * CFrame.Angles(0, joint[3], 0)
		end
	end
	if not id or not item then
		return
	end
	local held = World.prop(id)
	held.Name = "Held"
	local _, box = held:GetBoundingBox()
	local small = if item.uses then 1 else math.max(1, 0.85 / math.max(box.X, box.Y, box.Z)) -- a tin would be lost in a blocky fist
	held:ScaleTo(held:GetScale() * (item.size or small))
	if item.bulk then
		for _, piece in held:GetDescendants() do
			if piece:IsA("BasePart") then
				piece.Size *= Vector3.new(item.bulk, 1, 1)
			end
		end
	end
	held:SetAttribute("Item", id)
	local part = held.PrimaryPart :: BasePart
	local grip = part.CFrame:ToObjectSpace(held:GetPivot())
	part.Anchored, part.CanQuery = false, false
	local weld = Instance.new("Weld")
	weld.Name = "Hold"
	weld.Part0, weld.Part1 = root, part
	weld.C0, weld.C1 = CFrame.new(0.6, 0.4, -1.5), grip
	weld.Parent = part
	for _, trim in held:GetDescendants() do
		if trim:IsA("BasePart") and trim ~= part then
			local stick = Instance.new("Weld")
			stick.Part0, stick.Part1, stick.C0 = part, trim, part.CFrame:ToObjectSpace(trim.CFrame)
			stick.Name = "Seat"
			stick:SetAttribute("Rest", stick.C0) -- clients pull a magazine out from here
			stick.Parent = trim
			trim.Anchored = false
		end
	end
	local torso = character:FindFirstChild("UpperTorso") :: BasePart?
	for _, side in { { "Right", item.hand, 1 }, { "Left", item.leftBody or item.left, -1 } } :: { { any } } do
		local hand = character:FindFirstChild(side[1] .. "Hand")
		local root2 = character:FindFirstChild(side[1] .. "UpperArm")
		local touch = hand and hand:FindFirstChild(side[1] .. "GripAttachment")
		if side[2] and touch and root2 then
			local at = Instance.new("Attachment")
			at.Name = side[1]
			at.CFrame = grip * (CFrame.new(side[2].Position * (item.size or 1)) * side[2].Rotation)
			at.Parent = part
			local pole: Attachment? = nil
			if torso then
				local poleName = side[1] .. "ElbowPole"
				pole = torso:FindFirstChild(poleName) :: Attachment?
				if not pole then
					pole = Instance.new("Attachment")
					pole.Name = poleName
					pole.Position = Vector3.new(1.5 * side[3], -0.9, 1.1)
					pole.Parent = torso
				end
			end
			local ik = Instance.new("IKControl")
			ik.Name = "Hold" .. side[1]
			ik.Type = Enum.IKControlType.Transform
			ik.Priority = 1
			ik.ChainRoot, ik.EndEffector, ik.Target = root2, touch, at
			ik.Pole = pole
			ik.SmoothTime = 0.05
			ik.Parent = humanoid
		end
	end
	if item.light then
		local glowSpot = Instance.new("Attachment")
		glowSpot.Name = "LightSpot"
		glowSpot.CFrame = grip * CFrame.new(0, if id == "torch" then 1.48 elseif id == "lantern" then -0.68 else 0.5, 0)
		glowSpot.Parent = part
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Brightness, lamp.Range, lamp.Shadows = item.light, 2.4, 28, true
		lamp.Parent = glowSpot
		if id == "torch" then
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 224, 130)),
				ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 132, 34)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 28, 8)),
			})
			fire.LightEmission = 1
			fire.LightInfluence = 0
			fire.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.34),
				NumberSequenceKeypoint.new(0.5, 0.24),
				NumberSequenceKeypoint.new(1, 0.04),
			})
			fire.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(0.7, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			})
			fire.Lifetime = NumberRange.new(0.24, 0.45)
			fire.Rate = 36
			fire.Speed = NumberRange.new(1.3, 2.6)
			fire.SpreadAngle = Vector2.new(15, 15)
			fire.Acceleration = Vector3.new(0, 4.5, 0)
			fire.RotSpeed = NumberRange.new(-120, 120)
			fire.Rotation = NumberRange.new(0, 360)
			fire.LockedToPart = true
			fire.Parent = glowSpot
			local smoke = Instance.new("ParticleEmitter")
			smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
			smoke.Color = ColorSequence.new(Color3.fromRGB(48, 44, 40))
			smoke.Size = NumberSequence.new(0.18, 0.55)
			smoke.Transparency = NumberSequence.new(0.75, 1)
			smoke.Lifetime = NumberRange.new(0.5, 1.0)
			smoke.Rate = 8
			smoke.Speed = NumberRange.new(1.5, 2.8)
			smoke.SpreadAngle = Vector2.new(16, 16)
			smoke.Acceleration = Vector3.new(0, 3, 0)
			smoke.Parent = glowSpot
		end
	end
	if Registry.supports(id) then
		held:AddTag("Skinnable") -- clients paint it as its Skin attribute says
	end
	held:SetAttribute("Since", workspace:GetServerTimeNow())
	held.Parent = character
end

return Holding

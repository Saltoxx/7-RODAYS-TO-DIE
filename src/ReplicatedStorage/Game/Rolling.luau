--!strict
-- Turns the wheels, forks and steering wheels of every vehicle nearby, and runs its engine sound. Only for the eye, so each player's own game does it.
local Sounds = require(script.Parent.Sounds)
local Vehicles = require(script.Parent.Vehicles)
local PITCH = { minibike = 1.7, motorcycle = 1.4 }

local NEAR = 260
type State = { roll: number, steer: number, motors: { [Motor6D]: Vehicles.Joint }, engine: Sound? }
local known: { [Model]: State } = {}

return function(folder: Instance, eye: Vector3, dt: number)
	for model in known do
		if not model.Parent then
			known[model] = nil
		end
	end
	for _, model in folder:GetChildren() do
		local spec = Vehicles.SPECS[model:GetAttribute("Vehicle") :: string]
		local chassis = model:FindFirstChild("Chassis") :: BasePart?
		local seat = model:FindFirstChild("DriverSeat") :: VehicleSeat?
		if not spec or not chassis or not seat or not model:GetAttribute("Rigged") or (chassis.Position - eye).Magnitude > NEAR then
			continue
		end
		local rig = Vehicles.RIGS[spec.id]
		local s = known[model :: Model]
		if not s then
			s = { roll = 0, steer = 0, motors = {} }
			known[model :: Model] = s
		end
		if not next(s.motors) then
			for i, joint in rig.joints do
				local motor = chassis:FindFirstChild("Joint" .. i) :: Motor6D?
				if motor then
					s.motors[motor] = joint
				end
			end
		end
		local on = seat.Occupant ~= nil and spec.fuelMax > 0 and (model:GetAttribute("Fuel") or 0) > 0
		if on then
			local engine = s.engine or Sounds.loop("engine", chassis)
			s.engine = engine
			engine.Playing = true
			engine.PlaybackSpeed = (PITCH[spec.id] or 1) * (1 + 1.1 * math.min(1, chassis.AssemblyLinearVelocity.Magnitude / spec.maxSpeed))
		elseif s.engine then
			s.engine.Playing = false
		end
		s.roll = (s.roll + chassis.AssemblyLinearVelocity:Dot(chassis.CFrame.LookVector) / rig.radius * dt) % (2 * math.pi)
		s.steer += (seat.SteerFloat - s.steer) * (1 - math.exp(-8 * dt))
		for motor, joint in s.motors do
			motor.Transform = motor.C0:Inverse() * Vehicles.pose(spec, joint, s.steer, s.roll)
		end
	end
end

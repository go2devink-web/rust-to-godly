-- Builds the sword in the player's hand (blade, guard, grip, pommel) and swings it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Swords = {}

local swings = {}

local function newSwordPart(props)
	local p = Instance.new("Part")
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Material = Enum.Material.Metal
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		p[key] = value
	end
	return p
end

local function findHand(character)
	return character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
end

local function gripCFrame(hand)
	return hand.CFrame * CFrame.new(0, -0.55, -0.35) * CFrame.Angles(math.rad(-95), 0, math.rad(4))
end

function Swords.remove(character)
	local old = character:FindFirstChild("EquippedSword")
	if old then
		old:Destroy()
	end
end

function Swords.equip(character, tier)
	Swords.remove(character)
	local hand = findHand(character)
	if not hand then
		return nil
	end
	local sword = Config.swordForTier(tier)
	local base = gripCFrame(hand)

	local model = Instance.new("Model")
	model.Name = "EquippedSword"
	model.Parent = character

	local blade = newSwordPart({
		Name = "Blade",
		Size = Vector3.new(0.36, 5.6, 1.15),
		Color = sword.color,
		Material = (tier >= 3) and Enum.Material.Neon or Enum.Material.Metal,
		CFrame = base,
	})
	blade.Parent = model
	model.PrimaryPart = blade

	local guard = newSwordPart({
		Name = "Guard",
		Size = Vector3.new(0.7, 0.45, 3.6),
		Color = Color3.fromRGB(196, 162, 74),
		Material = Enum.Material.Metal,
		CFrame = base * CFrame.new(0, -2.95, 0),
	})
	guard.Parent = model

	local grip = newSwordPart({
		Name = "Grip",
		Size = Vector3.new(0.55, 2.2, 0.55),
		Color = Color3.fromRGB(74, 48, 34),
		Material = Enum.Material.Wood,
		CFrame = base * CFrame.new(0, -4.15, 0),
	})
	grip.Parent = model

	local pommel = newSwordPart({
		Name = "Pommel",
		Size = Vector3.new(0.85, 0.85, 0.85),
		Color = Color3.fromRGB(210, 176, 90),
		Material = Enum.Material.Metal,
		CFrame = base * CFrame.new(0, -5.4, 0),
	})
	pommel.Parent = model

	for _, part in ipairs({ guard, grip, pommel }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = blade
		weld.Part1 = part
		weld.Parent = part
	end

	if tier >= 2 then
		local light = Instance.new("PointLight")
		light.Color = sword.glow
		light.Range = 8 + tier * 4
		light.Brightness = 0.6 + tier * 0.5
		light.Parent = blade
	end

	local motor = Instance.new("Motor6D")
	motor.Name = "SwordMotor"
	motor.Part0 = hand
	motor.Part1 = blade
	motor.C0 = base
	motor.C1 = CFrame.new()
	motor.Parent = hand

	return model
end

function Swords.swing(character, swingDuration)
	local hand = findHand(character)
	if not hand then
		return
	end
	local motor = hand:FindFirstChild("SwordMotor")
	local blade = character:FindFirstChild("EquippedSword")
	if not motor then
		return
	end
	if not blade then
		return
	end

	swings[hand] = {
		motor = motor,
		base = motor.C0,
		elapsed = 0,
		duration = swingDuration or Config.SwingDuration,
	}
end

function Swords.update(dt)
	for hand, state in pairs(swings) do
		if not hand.Parent or not state.motor.Parent then
			swings[hand] = nil
		else
			state.elapsed = state.elapsed + dt
			local t = math.clamp(state.elapsed / state.duration, 0, 1)
			local arc = math.sin(t * math.pi)
			local yaw = math.rad(-90 + 180 * t)
			local pitch = math.rad(-26 * arc)
			state.motor.C0 = state.base * CFrame.Angles(pitch, yaw, 0)
			if t >= 1 then
				state.motor.C0 = state.base
				swings[hand] = nil
			end
		end
	end
end

return Swords

-- Medieval enemies built as proper R15-style humanoid rigs: LowerTorso, UpperTorso,
-- Head, arms with hands, legs with feet, all joined with Motor6D joints (standard
-- R15 joint names) so the models can drive normal Roblox animations.
--
-- The AI still moves the anchored HumanoidRootPart with CFrame, so combat behaviour
-- is unchanged. Limbs are animated procedurally (walk swing, idle sway, attack swing).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Enemies = {}

local list = {}
local arrows = {}
local shockwaves = {}
local folder = nil
local rng = Random.new(4242)

Enemies.targets = {}
Enemies.onKill = nil
Enemies.onHitPlayer = nil
Enemies.onBossSummon = nil
Enemies.onWardenAlert = nil
Enemies.onHit = nil

local GOBLIN = Color3.fromRGB(112, 190, 108)
local GOBLIN_DARK = Color3.fromRGB(84, 150, 82)
local BONE = Color3.fromRGB(234, 230, 210)
local BONE_DARK = Color3.fromRGB(190, 186, 166)
local STEEL = Color3.fromRGB(178, 186, 200)
local DARK_STEEL = Color3.fromRGB(92, 98, 114)
local WOOD = Color3.fromRGB(96, 66, 42)
local OGRE = Color3.fromRGB(158, 118, 78)
local OGRE_DARK = Color3.fromRGB(120, 88, 58)
local SHADOW = Color3.fromRGB(26, 22, 24)
local LEATHER = Color3.fromRGB(110, 82, 54)
local CLOTH = Color3.fromRGB(58, 84, 62)
local MOSS = Color3.fromRGB(86, 124, 70)

local function newRigPart(name, size, color, material, transparency)
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Size = size
	piece.Anchored = false
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.Massless = true
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth
	piece.Material = material or Enum.Material.Slate
	piece.Color = color
	piece.Transparency = transparency or 0
	return piece
end

-- Small drifting motes above a part. Kept out of dress() functions because the
-- offline model preview parses those line by line and skips plain function calls.
local function addMotes(parent, bright, dim, rate)
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "Motes"
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.Color = ColorSequence.new(bright, dim)
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.42),
		NumberSequenceKeypoint.new(1, 0),
	})
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.Lifetime = NumberRange.new(0.9, 1.8)
	motes.Rate = rate or 14
	motes.Speed = NumberRange.new(0.4, 1.2)
	motes.SpreadAngle = Vector2.new(30, 30)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.LightEmission = 0.9
	motes.Parent = parent
end

-- A quadruped body: horizontal barrel, four legs on Motor6D joints (so they can
-- swing), three fanned necks with a head each, a tail and a spine ridge.
-- Front is -Z, same as every other enemy. This exists because a hound built on the
-- humanoid rig can only ever look like a person in a dog mask.
local function buildBeastBody(model, root, spec)
	local S = spec.scale
	local ASH = spec.skin
	local DARK = spec.legColor or ASH
	local SOUL = spec.glowColor or Color3.fromRGB(255, 140, 50)
	local EMBER = Color3.fromRGB(255, 60, 40)
	local rig = { legs = {} }

	local function place(name, size, offset, color, material, rx, ry, rz)
		local p = newRigPart(name, size * S, color or ASH, material or Enum.Material.Slate)
		p.CFrame = root.CFrame
			* CFrame.new(offset.X * S, offset.Y * S, offset.Z * S)
			* CFrame.Angles(rx or 0, ry or 0, rz or 0)
		p.Parent = model
		return p
	end

	local function weld(parent, child)
		local w = Instance.new("WeldConstraint")
		w.Part0 = parent
		w.Part1 = child
		w.Parent = child
		return w
	end

	local torso = place("Torso", Vector3.new(1.55, 1.25, 3.4), Vector3.new(0, 0, 0), ASH)
	local chest = place("Chest", Vector3.new(1.75, 1.35, 1.3), Vector3.new(0, 0.05, -1.75), ASH)
	local hips = place("Hips", Vector3.new(1.4, 1.15, 1.1), Vector3.new(0, 0, 1.75), DARK)
	weld(torso, chest)
	weld(torso, hips)

	-- spine ridge, dark and spiked, reads from the side
	for i = 1, 5 do
		local spike = place("SpineSpike", Vector3.new(0.34, 0.8 - i * 0.06, 0.34),
			Vector3.new(0, 0.75, -1.1 + i * 0.55), Color3.fromRGB(58, 52, 60), Enum.Material.Slate, math.rad(-18), 0, 0)
		weld(torso, spike)
	end

	-- a hot seam down the back, the "breathes fire" tell, with embers rising off it
	local seam = place("EmberSeam", Vector3.new(0.34, 0.2, 2.9), Vector3.new(0, 0.68, 0), SOUL, Enum.Material.Neon)
	weld(torso, seam)

	local embers = Instance.new("ParticleEmitter")
	embers.Name = "Embers"
	embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	embers.Color = ColorSequence.new(Color3.fromRGB(255, 150, 60), Color3.fromRGB(255, 50, 20))
	embers.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.7),
		NumberSequenceKeypoint.new(1, 0),
	})
	embers.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	embers.Lifetime = NumberRange.new(0.5, 1.2)
	embers.Rate = 30
	embers.Speed = NumberRange.new(1.5, 4.5)
	embers.SpreadAngle = Vector2.new(35, 35)
	embers.EmissionDirection = Enum.NormalId.Top
	embers.LightEmission = 0.8
	embers.Parent = seam

	-- glowing cracks in the shoulders, so the fire shows from the side too
	for _, side in ipairs({ -1, 1 }) do
		local crack = place("EmberCrack", Vector3.new(0.14, 0.9, 0.5),
			Vector3.new(0.86 * side, 0.1, -1.2), SOUL, Enum.Material.Neon, 0, 0, math.rad(18 * side))
		weld(chest, crack)
	end

	-- three heads on fanned necks, spread wide enough to read as three
	local heads = {
		{ x = 0, z = -2.7, y = 0.9, yaw = 0, neck = 0 },
		{ x = -0.98, z = -2.35, y = 0.82, yaw = math.rad(30), neck = -0.72 },
		{ x = 0.98, z = -2.35, y = 0.82, yaw = math.rad(-30), neck = 0.72 },
	}
	for index, spot in ipairs(heads) do
		local forwardX = -math.sin(spot.yaw)
		local forwardZ = -math.cos(spot.yaw)
		local neck = place("Neck" .. index, Vector3.new(0.58, 0.58, 1.45),
			Vector3.new(spot.neck, spot.y - 0.4, spot.z + 0.8), ASH, nil, math.rad(12), spot.yaw, 0)
		weld(chest, neck)

		local head = place("Head" .. index, Vector3.new(0.92, 0.85, 1.15), Vector3.new(spot.x, spot.y, spot.z), ASH, nil, 0, spot.yaw, 0)
		weld(neck, head)

		local snout = place("Snout", Vector3.new(0.58, 0.48, 0.8),
			Vector3.new(spot.x + forwardX * 0.86, spot.y - 0.16, spot.z + forwardZ * 0.86), Color3.fromRGB(120, 110, 120), nil, 0, spot.yaw, 0)
		weld(head, snout)

		local jaw = place("Jaw", Vector3.new(0.54, 0.2, 0.75),
			Vector3.new(spot.x + forwardX * 0.88, spot.y - 0.44, spot.z + forwardZ * 0.88), Color3.fromRGB(70, 62, 70), nil, 0, spot.yaw, 0)
		weld(head, jaw)

		-- a lit throat, so the mouth reads as the source of the fireball
		local mouth = place("MouthGlow", Vector3.new(0.46, 0.14, 0.5),
			Vector3.new(spot.x + forwardX * 0.95, spot.y - 0.34, spot.z + forwardZ * 0.95), EMBER, Enum.Material.Neon, 0, spot.yaw, 0)
		weld(head, mouth)

		for _, side in ipairs({ -1, 1 }) do
			local eye = place("Eye", Vector3.new(0.2, 0.18, 0.12),
				Vector3.new(spot.x + forwardX * 0.58 - math.cos(spot.yaw) * 0.24 * side,
					spot.y + 0.15,
					spot.z + forwardZ * 0.58 + math.sin(spot.yaw) * 0.24 * side),
				EMBER, Enum.Material.Neon, 0, spot.yaw, 0)
			weld(head, eye)

			local ear = place("Ear", Vector3.new(0.18, 0.58, 0.32),
				Vector3.new(spot.x - math.cos(spot.yaw) * 0.32 * side, spot.y + 0.62, spot.z + math.sin(spot.yaw) * 0.32 * side + 0.12),
				ASH, nil, 0, spot.yaw, math.rad(-16 * side))
			weld(head, ear)
		end
	end

	-- legs: front pair and back pair, each upper/lower/paw, pivoting at the shoulder
	local legSpots = {
		{ x = -0.62, z = -1.45, front = true },
		{ x = 0.62, z = -1.45, front = true },
		{ x = -0.62, z = 1.5, front = false },
		{ x = 0.62, z = 1.5, front = false },
	}
	for index, spot in ipairs(legSpots) do
		local pivot = root.CFrame * CFrame.new(spot.x * S, -0.42 * S, spot.z * S)
		local upper = newRigPart("UpperLeg", Vector3.new(0.44, 1.15, 0.44) * S, DARK, Enum.Material.Slate)
		upper.CFrame = CFrame.new(pivot.Position + Vector3.new(0, -0.6 * S, 0))
		upper.Parent = model

		local motor = Instance.new("Motor6D")
		motor.Name = "LegJoint" .. index
		motor.Part0 = torso
		motor.Part1 = upper
		motor.C0 = torso.CFrame:Inverse() * pivot
		motor.C1 = upper.CFrame:Inverse() * pivot
		motor.Parent = torso

		local lower = place("LowerLeg", Vector3.new(0.34, 1.05, 0.34),
			Vector3.new(spot.x, -1.72, spot.z + (spot.front and -0.06 or 0.06)), DARK)
		weld(upper, lower)

		local paw = place("Paw", Vector3.new(0.52, 0.28, 0.72),
			Vector3.new(spot.x, -2.28, spot.z + (spot.front and -0.12 or 0.12)), Color3.fromRGB(70, 62, 70))
		weld(upper, paw)

		rig.legs[index] = { motor = motor, rest = motor.C0, diagonal = index % 2 == 1 }
	end

	-- tail: three segments kinked upward
	local tailA = place("TailA", Vector3.new(0.4, 0.4, 0.9), Vector3.new(0, 0.25, 2.55), ASH, nil, math.rad(-24), 0, 0)
	weld(hips, tailA)
	local tailB = place("TailB", Vector3.new(0.32, 0.32, 0.8), Vector3.new(0, 0.62, 3.15), ASH, nil, math.rad(-34), 0, 0)
	weld(tailA, tailB)
	local tailTip = place("TailTip", Vector3.new(0.34, 0.34, 0.34), Vector3.new(0, 1.0, 3.6), EMBER, Enum.Material.Neon)
	weld(tailB, tailTip)

	-- collar and a stud, so it reads as something that was chained up
	local collar = place("Collar", Vector3.new(1.9, 0.35, 0.6), Vector3.new(0, 0.35, -1.35), Color3.fromRGB(160, 164, 176), Enum.Material.Metal)
	weld(torso, collar)
	local stud = place("CollarStud", Vector3.new(0.34, 0.34, 0.34), Vector3.new(0, 0.55, -1.35), EMBER, Enum.Material.Neon)
	weld(collar, stud)

	return { rig = rig, torso = torso, chest = chest, head = heads[1] and model:FindFirstChild("Head1") }
end

-- Quadruped gait: diagonal pairs move together, body bobs, tail swings.
local function animateBeast(enemy, dt)
	local rig = enemy.rig
	if not rig or not rig.legs then
		return
	end
	local moving = enemy.isMoving
	enemy.animPhase = enemy.animPhase + dt * (moving and 10 or 2.2)
	local swing = math.sin(enemy.animPhase) * (moving and 0.6 or 0.06)
	for _, leg in ipairs(rig.legs) do
		local sign = leg.diagonal and 1 or -1
		leg.motor.C0 = leg.rest * CFrame.Angles(swing * sign, 0, 0)
	end
end

-- Builds the standard humanoid body. All sizes and offsets are in "unscaled" studs
-- and multiplied by spec.scale, so the same rig serves a goblin and an ogre.
local function buildBody(model, root, spec)
	local S = spec.scale
	local skin = spec.skin
	local material = spec.material or Enum.Material.Slate
	local body = { scale = S, root = root }

	local function weld(parent, child)
		local w = Instance.new("WeldConstraint")
		w.Part0 = parent
		w.Part1 = child
		w.Parent = child
		return w
	end

	local function at(name, size, x, y, z, color, mat, transparency)
		local piece = newRigPart(name, size * S, color, mat or material, transparency)
		piece.CFrame = root.CFrame * CFrame.new(x * S, y * S, z * S)
		piece.Parent = model
		return piece
	end

	local function attach(parent, name, size, offset, color, mat, rx, ry, rz)
		local piece = newRigPart(name, size * S, color, mat or material)
		piece.CFrame = parent.CFrame
			* CFrame.new(offset.X * S, offset.Y * S, offset.Z * S)
			* CFrame.Angles(rx or 0, ry or 0, rz or 0)
		piece.Parent = model
		weld(parent, piece)
		return piece
	end

	local lowerTorso = at("LowerTorso", Vector3.new(1.9, 0.7, 1.05), 0, 0.05, 0, spec.legColor or skin)
	local upperTorso = at("UpperTorso", Vector3.new(2.1, 2, 1.05), 0, 1.3, 0, spec.torsoColor or skin)
	local head = at("Head", Vector3.new(1.5, 1.5, 1.5), 0, 2.85, 0, spec.headColor or skin)

	local upperArmL = at("LeftUpperArm", Vector3.new(0.85, 1.4, 0.85), -1.5, 1.5, 0, spec.armColor or skin)
	local lowerArmL = at("LeftLowerArm", Vector3.new(0.75, 1.2, 0.75), -1.5, 0.2, 0, spec.armColor or skin)
	local handL = at("LeftHand", Vector3.new(0.65, 0.6, 0.65), -1.5, -0.55, 0, spec.handColor or spec.armColor or skin)

	local upperArmR = at("RightUpperArm", Vector3.new(0.85, 1.4, 0.85), 1.5, 1.5, 0, spec.armColor or skin)
	local lowerArmR = at("RightLowerArm", Vector3.new(0.75, 1.2, 0.75), 1.5, 0.2, 0, spec.armColor or skin)
	local handR = at("RightHand", Vector3.new(0.65, 0.6, 0.65), 1.5, -0.55, 0, spec.handColor or spec.armColor or skin)

	local upperLegL = at("LeftUpperLeg", Vector3.new(0.95, 1.5, 0.95), -0.55, -1.2, 0, spec.legColor or skin)
	local lowerLegL = at("LeftLowerLeg", Vector3.new(0.85, 1.4, 0.85), -0.55, -2.65, 0, spec.legColor or skin)
	local footL = at("LeftFoot", Vector3.new(0.9, 0.5, 1.3), -0.55, -3.45, -0.2, spec.bootColor or spec.legColor or skin)

	local upperLegR = at("RightUpperLeg", Vector3.new(0.95, 1.5, 0.95), 0.55, -1.2, 0, spec.legColor or skin)
	local lowerLegR = at("RightLowerLeg", Vector3.new(0.85, 1.4, 0.85), 0.55, -2.65, 0, spec.legColor or skin)
	local footR = at("RightFoot", Vector3.new(0.9, 0.5, 1.3), 0.55, -3.45, -0.2, spec.bootColor or spec.legColor or skin)

	local function joint(name, parent, child, px, py, pz)
		local pivot = root.CFrame * CFrame.new(px * S, py * S, pz * S)
		local motor = Instance.new("Motor6D")
		motor.Name = name
		motor.Part0 = parent
		motor.Part1 = child
		motor.C0 = parent.CFrame:Inverse() * pivot
		motor.C1 = child.CFrame:Inverse() * pivot
		motor.Parent = parent
		return motor
	end

	local rootJoint = joint("RootJoint", root, lowerTorso, 0, 0.4, 0)
	local waist = joint("Waist", lowerTorso, upperTorso, 0, 0.4, 0)
	local neck = joint("Neck", upperTorso, head, 0, 2.1, 0)

	local shoulderL = joint("LeftShoulder", upperTorso, upperArmL, -1.5, 2.2, 0)
	local shoulderR = joint("RightShoulder", upperTorso, upperArmR, 1.5, 2.2, 0)
	joint("LeftElbow", upperArmL, lowerArmL, -1.5, 0.9, 0)
	joint("RightElbow", upperArmR, lowerArmR, 1.5, 0.9, 0)
	joint("LeftWrist", lowerArmL, handL, -1.5, -0.25, 0)
	joint("RightWrist", lowerArmR, handR, 1.5, -0.25, 0)

	local hipL = joint("LeftHip", lowerTorso, upperLegL, -0.55, -0.45, 0)
	local hipR = joint("RightHip", lowerTorso, upperLegR, 0.55, -0.45, 0)
	local kneeL = joint("LeftKnee", upperLegL, lowerLegL, -0.55, -1.95, 0)
	local kneeR = joint("RightKnee", upperLegR, lowerLegR, 0.55, -1.95, 0)
	local ankleL = joint("LeftAnkle", lowerLegL, footL, -0.55, -3.2, 0)
	local ankleR = joint("RightAnkle", lowerLegR, footR, 0.55, -3.2, 0)

	body.rig = {
		rootJoint = { motor = rootJoint, rest = rootJoint.C0 },
		waist = { motor = waist, rest = waist.C0 },
		neck = { motor = neck, rest = neck.C0 },
		shoulderL = { motor = shoulderL, rest = shoulderL.C0 },
		shoulderR = { motor = shoulderR, rest = shoulderR.C0 },
		hipL = { motor = hipL, rest = hipL.C0 },
		hipR = { motor = hipR, rest = hipR.C0 },
		kneeL = { motor = kneeL, rest = kneeL.C0 },
		kneeR = { motor = kneeR, rest = kneeR.C0 },
		ankleL = { motor = ankleL, rest = ankleL.C0 },
		ankleR = { motor = ankleR, rest = ankleR.C0 },
	}

	body.lowerTorso = lowerTorso
	body.upperTorso = upperTorso
	body.head = head
	body.upperArmL = upperArmL
	body.upperArmR = upperArmR
	body.lowerArmL = lowerArmL
	body.lowerArmR = lowerArmR
	body.handL = handL
	body.handR = handR
	body.upperLegL = upperLegL
	body.upperLegR = upperLegR
	body.lowerLegL = lowerLegL
	body.lowerLegR = lowerLegR
	body.footL = footL
	body.footR = footR
	body.attach = attach
	body.weld = weld

	return body
end

local KINDS = {
	Goblin = {
		hp = 30,
		speed = 11,
		damage = 28,
		reward = 4,
		reach = 4.2,
		scale = 0.8,
		skin = GOBLIN,
		torsoColor = GOBLIN,
		legColor = GOBLIN_DARK,
		barHeight = 4.3,		dress = function(body)
			local attach = body.attach
			attach(body.upperTorso, "Tunic", Vector3.new(2.2, 1.5, 1.15), Vector3.new(0, -0.1, 0), LEATHER, Enum.Material.Fabric)
			attach(body.upperTorso, "Belt", Vector3.new(2.25, 0.22, 1.2), Vector3.new(0, -0.8, 0), Color3.fromRGB(48, 36, 26), Enum.Material.Fabric)
			attach(body.head, "EarL", Vector3.new(0.3, 0.9, 0.5), Vector3.new(-0.85, 0.1, 0.05), GOBLIN_DARK, nil, 0, 0, math.rad(22))
			attach(body.head, "EarR", Vector3.new(0.3, 0.9, 0.5), Vector3.new(0.85, 0.1, 0.05), GOBLIN_DARK, nil, 0, 0, math.rad(-22))
			attach(body.head, "EyeL", Vector3.new(0.3, 0.3, 0.12), Vector3.new(-0.32, 0.15, -0.78), Color3.fromRGB(255, 240, 140), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.3, 0.12), Vector3.new(0.32, 0.15, -0.78), Color3.fromRGB(255, 240, 140), Enum.Material.Neon)
			attach(body.head, "Brow", Vector3.new(1.05, 0.14, 0.12), Vector3.new(0, 0.42, -0.78), GOBLIN_DARK)
			attach(body.head, "Mouth", Vector3.new(0.6, 0.2, 0.1), Vector3.new(0, -0.4, -0.78), SHADOW)
			attach(body.head, "Teeth", Vector3.new(0.42, 0.1, 0.08), Vector3.new(0, -0.32, -0.8), Color3.fromRGB(250, 246, 230))
			local club = attach(body.handR, "Club", Vector3.new(0.4, 2.2, 0.4), Vector3.new(0, -0.9, 0), WOOD, Enum.Material.Wood)
			attach(club, "ClubHead", Vector3.new(0.85, 0.8, 0.85), Vector3.new(0, 1.15, 0), WOOD, Enum.Material.Wood)

			-- scrappy goblin detail
			attach(body.head, "Nose", Vector3.new(0.28, 0.22, 0.34), Vector3.new(0, -0.1, -0.86), GOBLIN_DARK)
			attach(body.head, "Wart", Vector3.new(0.16, 0.16, 0.16), Vector3.new(0.42, 0.5, -0.5), GOBLIN_DARK)
			attach(body.upperTorso, "Sash", Vector3.new(0.3, 2.4, 1.1), Vector3.new(0, 0.1, 0), Color3.fromRGB(96, 62, 48), Enum.Material.Fabric, 0, 0, math.rad(30))
			attach(body.upperTorso, "Pouch", Vector3.new(0.55, 0.62, 0.42), Vector3.new(-0.72, -0.72, -0.44), LEATHER, Enum.Material.Fabric)
			attach(body.upperTorso, "PouchFlap", Vector3.new(0.58, 0.2, 0.45), Vector3.new(-0.72, -0.44, -0.44), Color3.fromRGB(132, 100, 66), Enum.Material.Fabric)
			attach(body.lowerTorso, "Loincloth", Vector3.new(1.5, 0.75, 1.1), Vector3.new(0, -0.32, -0.02), Color3.fromRGB(84, 62, 44), Enum.Material.Fabric)
			attach(body.footL, "ShoeL", Vector3.new(1.02, 0.34, 1.46), Vector3.new(0, -0.1, -0.04), LEATHER, Enum.Material.Fabric)
			attach(body.footR, "ShoeR", Vector3.new(1.02, 0.34, 1.46), Vector3.new(0, -0.1, -0.04), LEATHER, Enum.Material.Fabric)
			attach(body.upperArmL, "ArmBand", Vector3.new(0.95, 0.3, 0.95), Vector3.new(0, 0.4, 0), Color3.fromRGB(150, 104, 60), Enum.Material.Fabric)
			attach(club, "Stud1", Vector3.new(0.24, 0.24, 0.9), Vector3.new(0, 1.15, 0), Color3.fromRGB(120, 122, 118), Enum.Material.Metal)
			attach(club, "Stud2", Vector3.new(0.9, 0.24, 0.24), Vector3.new(0, 1.15, 0), Color3.fromRGB(120, 122, 118), Enum.Material.Metal)
		end,
	},
	GoblinWarrior = {
		hp = 90,
		speed = 9,
		damage = 50,
		reward = 16,
		reach = 5,
		scale = 0.95,
		skin = GOBLIN,
		torsoColor = GOBLIN,
		legColor = GOBLIN_DARK,
		barHeight = 4.3,
		dress = function(body)
			local attach = body.attach
			attach(body.upperTorso, "Tunic", Vector3.new(2.2, 1.5, 1.15), Vector3.new(0, -0.1, 0), LEATHER, Enum.Material.Fabric)
			attach(body.upperTorso, "Belt", Vector3.new(2.25, 0.22, 1.2), Vector3.new(0, -0.8, 0), Color3.fromRGB(48, 36, 26), Enum.Material.Fabric)
			attach(body.upperTorso, "PauldronL", Vector3.new(0.8, 0.35, 0.9), Vector3.new(-1.3, 1.15, 0), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.upperTorso, "PauldronR", Vector3.new(0.8, 0.35, 0.9), Vector3.new(1.3, 1.15, 0), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.head, "Helmet", Vector3.new(1.62, 0.62, 1.62), Vector3.new(0, 0.55, 0), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.3, 0.12), Vector3.new(-0.32, 0.15, -0.78), Color3.fromRGB(255, 240, 140), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.3, 0.12), Vector3.new(0.32, 0.15, -0.78), Color3.fromRGB(255, 240, 140), Enum.Material.Neon)
			attach(body.head, "Mouth", Vector3.new(0.6, 0.2, 0.1), Vector3.new(0, -0.4, -0.78), SHADOW)
			attach(body.head, "Tusks", Vector3.new(0.5, 0.18, 0.12), Vector3.new(0, -0.32, -0.8), Color3.fromRGB(250, 246, 230))
			attach(body.handL, "Shield", Vector3.new(1.7, 2.0, 0.26), Vector3.new(0, -0.2, -0.42), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.handL, "ShieldBoss", Vector3.new(0.5, 0.5, 0.2), Vector3.new(0, -0.1, -0.58), Color3.fromRGB(180, 176, 166), Enum.Material.Metal)
			local sword = attach(body.handR, "Sword", Vector3.new(0.24, 2.7, 0.45), Vector3.new(0, -1.15, -0.1), Color3.fromRGB(176, 180, 190), Enum.Material.Metal)
			attach(sword, "Crossguard", Vector3.new(0.8, 0.16, 0.22), Vector3.new(0, -1.3, 0), Color3.fromRGB(150, 120, 60), Enum.Material.Metal)

			-- warrior kit: plume, cheek guards, knee plates, steel-toed boots
			attach(body.head, "Plume", Vector3.new(0.18, 1.5, 0.5), Vector3.new(0, 1.28, 0.1), Color3.fromRGB(198, 64, 58), Enum.Material.Fabric)
			attach(body.head, "PlumeBase", Vector3.new(0.3, 0.2, 0.3), Vector3.new(0, 0.9, 0.1), Color3.fromRGB(150, 120, 60), Enum.Material.Metal)
			attach(body.head, "CheekL", Vector3.new(0.18, 0.6, 0.7), Vector3.new(-0.8, 0, -0.4), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.head, "CheekR", Vector3.new(0.18, 0.6, 0.7), Vector3.new(0.8, 0, -0.4), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.upperTorso, "Gorget", Vector3.new(1.5, 0.32, 1.1), Vector3.new(0, 1.0, 0), Color3.fromRGB(150, 144, 132), Enum.Material.Metal)
			attach(body.lowerTorso, "BeltBuckle", Vector3.new(0.4, 0.4, 0.2), Vector3.new(0, -0.1, -0.55), Color3.fromRGB(184, 148, 70), Enum.Material.Metal)
			attach(body.upperLegL, "ThighPlate", Vector3.new(1.05, 0.6, 1.05), Vector3.new(0, 0.45, -0.05), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.upperLegR, "ThighPlate", Vector3.new(1.05, 0.6, 1.05), Vector3.new(0, 0.45, -0.05), Color3.fromRGB(122, 114, 102), Enum.Material.Metal)
			attach(body.lowerLegL, "KneeL", Vector3.new(0.95, 0.4, 0.55), Vector3.new(0, 0.62, -0.42), Color3.fromRGB(150, 144, 132), Enum.Material.Metal)
			attach(body.lowerLegR, "KneeR", Vector3.new(0.95, 0.4, 0.55), Vector3.new(0, 0.62, -0.42), Color3.fromRGB(150, 144, 132), Enum.Material.Metal)
			attach(body.footL, "BootL", Vector3.new(1.1, 0.55, 1.42), Vector3.new(0, 0.05, -0.02), Color3.fromRGB(96, 92, 84), Enum.Material.Metal)
			attach(body.footR, "BootR", Vector3.new(1.1, 0.55, 1.42), Vector3.new(0, 0.05, -0.02), Color3.fromRGB(96, 92, 84), Enum.Material.Metal)
			attach(body.handL, "ShieldRim", Vector3.new(1.82, 2.12, 0.12), Vector3.new(0, -0.2, -0.52), Color3.fromRGB(150, 144, 132), Enum.Material.Metal)
			attach(sword, "Pommel", Vector3.new(0.4, 0.34, 0.4), Vector3.new(0, -1.48, 0), Color3.fromRGB(184, 148, 70), Enum.Material.Metal)
		end,
	},
	GoblinBrute = {
		hp = 260,
		speed = 6.5,
		damage = 100,
		reward = 30,
		reach = 6,
		scale = 1.35,
		skin = GOBLIN_DARK,
		torsoColor = GOBLIN_DARK,
		legColor = Color3.fromRGB(70, 120, 70),
		barHeight = 4.4,
		dress = function(body)
			local attach = body.attach
			attach(body.upperTorso, "Belly", Vector3.new(2.35, 1.4, 1.2), Vector3.new(0, -0.35, -0.05), GOBLIN_DARK)
			attach(body.lowerTorso, "Loincloth", Vector3.new(2.1, 0.8, 1.2), Vector3.new(0, -0.1, 0), Color3.fromRGB(74, 56, 40), Enum.Material.Fabric)
			attach(body.head, "Brow", Vector3.new(1.15, 0.18, 0.14), Vector3.new(0, 0.45, -0.78), GOBLIN_DARK)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.3, 0.12), Vector3.new(-0.32, 0.15, -0.78), Color3.fromRGB(255, 150, 60), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.3, 0.12), Vector3.new(0.32, 0.15, -0.78), Color3.fromRGB(255, 150, 60), Enum.Material.Neon)
			attach(body.head, "Mouth", Vector3.new(0.7, 0.24, 0.1), Vector3.new(0, -0.42, -0.78), SHADOW)
			attach(body.head, "Tusks", Vector3.new(0.7, 0.24, 0.14), Vector3.new(0, -0.3, -0.8), Color3.fromRGB(250, 246, 230))
			attach(body.head, "EarL", Vector3.new(0.32, 0.9, 0.5), Vector3.new(-0.85, 0.1, 0.05), GOBLIN_DARK, nil, 0, 0, math.rad(24))
			attach(body.head, "EarR", Vector3.new(0.32, 0.9, 0.5), Vector3.new(0.85, 0.1, 0.05), GOBLIN_DARK, nil, 0, 0, math.rad(-24))
			local club = attach(body.handR, "Club", Vector3.new(0.8, 3.4, 0.8), Vector3.new(0, -1.4, 0), WOOD, Enum.Material.Wood)
			attach(club, "ClubHead", Vector3.new(1.7, 1.5, 1.7), Vector3.new(0, 1.9, 0), WOOD, Enum.Material.Wood)

			-- brute: fur mantle, bone spurs, rope-wrapped club
			attach(body.upperTorso, "Mantle", Vector3.new(2.7, 0.9, 1.4), Vector3.new(0, 1.05, 0), Color3.fromRGB(64, 48, 36), Enum.Material.Fabric)
			attach(body.upperTorso, "MantleTrim", Vector3.new(2.8, 0.18, 1.45), Vector3.new(0, 0.66, 0), Color3.fromRGB(96, 74, 52), Enum.Material.Fabric)
			attach(body.upperArmL, "SpurL", Vector3.new(0.3, 0.9, 0.3), Vector3.new(0.35, 0.55, 0), BONE, nil, 0, 0, math.rad(-18))
			attach(body.upperArmR, "SpurR", Vector3.new(0.3, 0.9, 0.3), Vector3.new(-0.35, 0.55, 0), BONE, nil, 0, 0, math.rad(18))
			attach(body.head, "NoseRing", Vector3.new(0.42, 0.42, 0.1), Vector3.new(0, -0.3, -0.82), Color3.fromRGB(198, 162, 82), Enum.Material.Metal)
			attach(body.upperTorso, "BellyPlate1", Vector3.new(1.7, 0.14, 0.2), Vector3.new(0, -0.05, -0.62), GOBLIN_DARK)
			attach(body.upperTorso, "BellyPlate2", Vector3.new(1.5, 0.14, 0.2), Vector3.new(0, -0.42, -0.62), GOBLIN_DARK)
			attach(body.upperArmL, "WrapL", Vector3.new(1.0, 0.22, 1.0), Vector3.new(0, 0.2, 0), Color3.fromRGB(92, 70, 50), Enum.Material.Fabric)
			attach(body.upperArmR, "WrapR", Vector3.new(1.0, 0.22, 1.0), Vector3.new(0, 0.2, 0), Color3.fromRGB(92, 70, 50), Enum.Material.Fabric)
			attach(body.upperLegL, "KneeSpikeL", Vector3.new(0.34, 0.34, 0.5), Vector3.new(0, 0.6, -0.5), BONE)
			attach(body.upperLegR, "KneeSpikeR", Vector3.new(0.34, 0.34, 0.5), Vector3.new(0, 0.6, -0.5), BONE)
			for i = 1, 3 do
				attach(club, "Rope" .. i, Vector3.new(1.0, 0.16, 1.0), Vector3.new(0, -0.4 + i * 0.75, 0), Color3.fromRGB(120, 94, 62), Enum.Material.Fabric)
			end
			attach(club, "HeadSpike", Vector3.new(0.4, 0.9, 0.4), Vector3.new(0, 2.9, 0), BONE)
		end,
	},
	Skeleton = {
		hp = 55,
		speed = 9,
		damage = 40,
		reward = 7,
		reach = 4.6,
		scale = 0.98,
		skin = BONE,
		torsoColor = BONE,
		legColor = BONE_DARK,
		material = Enum.Material.Slate,
		barHeight = 4.6,
		dress = function(body)
			local attach = body.attach
			for i = 1, 3 do
				attach(body.upperTorso, "Rib" .. i, Vector3.new(2.0, 0.16, 0.16), Vector3.new(0, 0.55 - (i - 1) * 0.42, -0.55), BONE_DARK)
			end
			attach(body.lowerTorso, "Pelvis", Vector3.new(1.5, 0.5, 0.9), Vector3.new(0, 0.05, 0), BONE_DARK)
			attach(body.head, "EyeL", Vector3.new(0.34, 0.34, 0.14), Vector3.new(-0.32, 0.18, -0.76), SHADOW)
			attach(body.head, "EyeR", Vector3.new(0.34, 0.34, 0.14), Vector3.new(0.32, 0.18, -0.76), SHADOW)
			attach(body.head, "Nose", Vector3.new(0.16, 0.2, 0.12), Vector3.new(0, -0.05, -0.78), SHADOW)
			attach(body.head, "Jaw", Vector3.new(0.9, 0.24, 0.55), Vector3.new(0, -0.52, -0.35), BONE_DARK)
			attach(body.head, "Teeth", Vector3.new(0.7, 0.1, 0.1), Vector3.new(0, -0.4, -0.76), Color3.fromRGB(250, 246, 230))
			attach(body.upperTorso, "Cape", Vector3.new(1.7, 1.9, 0.1), Vector3.new(0, 0.1, 0.6), Color3.fromRGB(52, 44, 60), Enum.Material.Fabric)
			local sword = attach(body.handR, "RustyBlade", Vector3.new(0.24, 2.9, 0.5), Vector3.new(0, -1.2, -0.1), Color3.fromRGB(150, 132, 106), Enum.Material.Metal)
			attach(sword, "Hilt", Vector3.new(0.7, 0.2, 0.9), Vector3.new(0, -1.35, 0), Color3.fromRGB(96, 78, 58), Enum.Material.Metal)
			-- ancient vibes: moss patches and exactly one mushroom
			attach(body.head, "MossSkull", Vector3.new(0.72, 0.08, 0.58), Vector3.new(-0.22, 0.76, -0.12), MOSS, Enum.Material.Fabric)
			attach(body.upperTorso, "MossChest", Vector3.new(0.85, 0.07, 0.45), Vector3.new(0.34, 0.92, -0.54), MOSS, Enum.Material.Fabric)
			attach(body.upperLegL, "MossLeg", Vector3.new(0.68, 0.07, 0.34), Vector3.new(0, 0.6, -0.42), MOSS, Enum.Material.Fabric)
			local stem = attach(body.head, "MushroomStem", Vector3.new(0.13, 0.2, 0.13), Vector3.new(0.4, 0.9, 0.06), Color3.fromRGB(236, 228, 204), Enum.Material.SmoothPlastic)
			attach(stem, "MushroomCap", Vector3.new(0.32, 0.15, 0.32), Vector3.new(0, 0.14, 0), Color3.fromRGB(178, 62, 66), Enum.Material.SmoothPlastic)

			-- old bones: collarbones, spine, shoulder blades, cracked skull
			attach(body.upperTorso, "CollarL", Vector3.new(0.9, 0.16, 0.18), Vector3.new(-0.45, 0.95, -0.5), BONE, nil, 0, 0, math.rad(10))
			attach(body.upperTorso, "CollarR", Vector3.new(0.9, 0.16, 0.18), Vector3.new(0.45, 0.95, -0.5), BONE, nil, 0, 0, math.rad(-10))
			for i = 1, 4 do
				attach(body.upperTorso, "Spine" .. i, Vector3.new(0.26, 0.26, 0.24), Vector3.new(0, 0.75 - i * 0.42, 0.58), BONE_DARK)
			end
			attach(body.upperTorso, "BladeL", Vector3.new(0.5, 1.1, 0.14), Vector3.new(-0.6, 0.15, 0.72), BONE_DARK)
			attach(body.upperTorso, "BladeR", Vector3.new(0.5, 1.1, 0.14), Vector3.new(0.6, 0.15, 0.72), BONE_DARK)
			attach(body.lowerTorso, "HipBone", Vector3.new(1.7, 0.28, 0.3), Vector3.new(0, -0.32, -0.42), BONE_DARK)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.85, 0.9, 1.15), Vector3.new(0, -0.55, 0), Color3.fromRGB(44, 40, 50), Enum.Material.Fabric)
			attach(body.head, "JawTeeth", Vector3.new(0.62, 0.12, 0.12), Vector3.new(0, -0.42, -0.72), BONE)
			attach(body.head, "Crack", Vector3.new(0.08, 0.6, 0.1), Vector3.new(0.28, 0.52, -0.7), BONE_DARK, nil, 0, 0, math.rad(24))
			attach(body.head, "Socket", Vector3.new(0.5, 0.16, 0.1), Vector3.new(-0.32, 0.42, -0.76), BONE_DARK)
			attach(body.handL, "FingerBones", Vector3.new(0.5, 0.16, 0.18), Vector3.new(0, -0.3, -0.28), BONE_DARK)
		end,
	},
	Knight = {
		hp = 150,
		speed = 6.2,
		damage = 65,
		reward = 14,
		reach = 5.6,
		scale = 1.1,
		skin = Color3.fromRGB(132, 62, 72),
		torsoColor = Color3.fromRGB(132, 62, 72),
		legColor = Color3.fromRGB(78, 80, 92),
		bootColor = DARK_STEEL,
		material = Enum.Material.Metal,
		barHeight = 5.1,
		dress = function(body)
			local attach = body.attach
			attach(body.upperTorso, "Breastplate", Vector3.new(2.2, 1.5, 1.15), Vector3.new(0, 0.15, 0), STEEL, Enum.Material.Metal)
			attach(body.upperTorso, "PauldronL", Vector3.new(0.95, 0.5, 1.05), Vector3.new(-1.3, 1.05, 0), DARK_STEEL, Enum.Material.Metal)
			attach(body.upperTorso, "PauldronR", Vector3.new(0.95, 0.5, 1.05), Vector3.new(1.3, 1.05, 0), DARK_STEEL, Enum.Material.Metal)
			attach(body.lowerTorso, "Skirt", Vector3.new(2.0, 0.7, 1.1), Vector3.new(0, -0.2, 0), Color3.fromRGB(96, 40, 48), Enum.Material.Fabric)
			attach(body.head, "Helmet", Vector3.new(1.62, 1.42, 1.62), Vector3.new(0, 0.08, 0), STEEL, Enum.Material.Metal)
			attach(body.head, "Visor", Vector3.new(1.12, 0.16, 0.14), Vector3.new(0, 0.1, -0.82), SHADOW)
			attach(body.head, "Crest", Vector3.new(0.16, 0.72, 1.5), Vector3.new(0, 0.86, 0), Color3.fromRGB(224, 62, 62), Enum.Material.Neon)
			attach(body.handL, "Shield", Vector3.new(2.0, 2.4, 0.28), Vector3.new(0, -0.2, -0.45), DARK_STEEL, Enum.Material.Metal)
			attach(body.handL, "ShieldBoss", Vector3.new(0.6, 0.6, 0.2), Vector3.new(0, -0.1, -0.62), STEEL, Enum.Material.Metal)
			local sword = attach(body.handR, "Sword", Vector3.new(0.28, 3.0, 0.5), Vector3.new(0, -1.3, -0.1), STEEL, Enum.Material.Metal)
			attach(sword, "Crossguard", Vector3.new(1.1, 0.18, 0.28), Vector3.new(0, -1.35, 0), Color3.fromRGB(206, 172, 84), Enum.Material.Metal)

			-- knight: gorget, visor slits, house crest, cape, plate legs
			attach(body.upperTorso, "Gorget", Vector3.new(1.6, 0.34, 1.15), Vector3.new(0, 1.0, 0), DARK_STEEL, Enum.Material.Metal)
			attach(body.upperTorso, "Crest", Vector3.new(0.9, 1.0, 0.14), Vector3.new(0, 0.2, -0.6), Color3.fromRGB(224, 62, 62), Enum.Material.Fabric)
			attach(body.upperTorso, "CrestMark", Vector3.new(0.26, 0.7, 0.1), Vector3.new(0, 0.2, -0.68), Color3.fromRGB(206, 172, 84), Enum.Material.Metal)
			attach(body.upperTorso, "Cape", Vector3.new(2.0, 2.4, 0.14), Vector3.new(0, -0.35, 0.62), Color3.fromRGB(96, 40, 48), Enum.Material.Fabric)
			attach(body.head, "SlitL", Vector3.new(0.26, 0.1, 0.1), Vector3.new(-0.3, 0.1, -0.84), Color3.fromRGB(40, 30, 24), Enum.Material.Neon)
			attach(body.head, "SlitR", Vector3.new(0.26, 0.1, 0.1), Vector3.new(0.3, 0.1, -0.84), Color3.fromRGB(40, 30, 24), Enum.Material.Neon)
			attach(body.head, "HelmRim", Vector3.new(1.7, 0.14, 1.7), Vector3.new(0, -0.62, 0), DARK_STEEL, Enum.Material.Metal)
			attach(body.upperArmL, "PauldronRimL", Vector3.new(1.1, 0.14, 1.15), Vector3.new(0, 0.95, 0), STEEL, Enum.Material.Metal)
			attach(body.upperArmR, "PauldronRimR", Vector3.new(1.1, 0.14, 1.15), Vector3.new(0, 0.95, 0), STEEL, Enum.Material.Metal)
			attach(body.lowerArmL, "CuffL", Vector3.new(0.9, 0.3, 0.9), Vector3.new(0, -0.5, 0), DARK_STEEL, Enum.Material.Metal)
			attach(body.lowerArmR, "CuffR", Vector3.new(0.9, 0.3, 0.9), Vector3.new(0, -0.5, 0), DARK_STEEL, Enum.Material.Metal)
			attach(body.upperLegL, "PlateL", Vector3.new(1.05, 0.7, 1.05), Vector3.new(0, 0.4, -0.02), DARK_STEEL, Enum.Material.Metal)
			attach(body.upperLegR, "PlateR", Vector3.new(1.05, 0.7, 1.05), Vector3.new(0, 0.4, -0.02), DARK_STEEL, Enum.Material.Metal)
			attach(body.lowerLegL, "KneeL", Vector3.new(1.0, 0.42, 0.6), Vector3.new(0, 0.6, -0.4), STEEL, Enum.Material.Metal)
			attach(body.lowerLegR, "KneeR", Vector3.new(1.0, 0.42, 0.6), Vector3.new(0, 0.6, -0.4), STEEL, Enum.Material.Metal)
			attach(body.footL, "SabatonL", Vector3.new(1.1, 0.6, 1.44), Vector3.new(0, 0.05, -0.02), STEEL, Enum.Material.Metal)
			attach(body.footR, "SabatonR", Vector3.new(1.1, 0.6, 1.44), Vector3.new(0, 0.05, -0.02), STEEL, Enum.Material.Metal)
			attach(sword, "Pommel", Vector3.new(0.46, 0.4, 0.46), Vector3.new(0, -1.56, 0), Color3.fromRGB(206, 172, 84), Enum.Material.Metal)
		end,
	},
	Archer = {
		hp = 42,
		speed = 6.8,
		damage = 35,
		reward = 9,
		scale = 0.98,
		skin = Color3.fromRGB(214, 178, 132),
		torsoColor = CLOTH,
		legColor = Color3.fromRGB(78, 70, 56),
		bootColor = Color3.fromRGB(60, 46, 34),
		material = Enum.Material.Fabric,
		barHeight = 4.7,
		ranged = true,
		dress = function(body)
			local attach = body.attach
			attach(body.upperTorso, "Tunic", Vector3.new(2.2, 1.9, 1.15), Vector3.new(0, -0.05, 0), CLOTH, Enum.Material.Fabric)
			attach(body.upperTorso, "Strap", Vector3.new(0.25, 2.0, 1.2), Vector3.new(0.2, 0.1, 0), LEATHER, Enum.Material.Fabric)
			attach(body.head, "Hood", Vector3.new(1.62, 0.9, 1.62), Vector3.new(0, 0.4, 0.05), Color3.fromRGB(44, 66, 48), Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.28, 0.28, 0.12), Vector3.new(-0.32, 0.1, -0.78), Color3.fromRGB(255, 236, 150), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.28, 0.28, 0.12), Vector3.new(0.32, 0.1, -0.78), Color3.fromRGB(255, 236, 150), Enum.Material.Neon)
			attach(body.head, "Scarf", Vector3.new(1.5, 0.35, 1.5), Vector3.new(0, -0.6, 0), Color3.fromRGB(120, 60, 50), Enum.Material.Fabric)
			attach(body.upperTorso, "Quiver", Vector3.new(0.55, 1.6, 0.55), Vector3.new(0.45, 0.35, 0.72), LEATHER, Enum.Material.Wood, math.rad(12))
			for i = 1, 3 do
				attach(body.upperTorso, "Arrow" .. i, Vector3.new(0.08, 0.7, 0.08), Vector3.new(0.45 + (i - 2) * 0.16, 1.15, 0.72), Color3.fromRGB(220, 200, 150))
			end
			attach(body.handL, "Bow", Vector3.new(0.16, 2.8, 0.16), Vector3.new(0, -0.35, -0.35), WOOD, Enum.Material.Wood)
			attach(body.handL, "BowString", Vector3.new(0.05, 2.6, 0.05), Vector3.new(0, -0.35, -0.12), Color3.fromRGB(240, 238, 230))

			-- archer: hood brim, mask, bracers, pouches, wrapped knees
			attach(body.head, "Brim", Vector3.new(1.85, 0.16, 1.5), Vector3.new(0, 0.55, -0.25), Color3.fromRGB(38, 58, 42), Enum.Material.Fabric)
			attach(body.head, "Mask", Vector3.new(1.5, 0.5, 0.2), Vector3.new(0, -0.3, -0.72), Color3.fromRGB(66, 50, 44), Enum.Material.Fabric)
			attach(body.head, "MaskStitch", Vector3.new(0.3, 0.06, 0.08), Vector3.new(-0.35, -0.3, -0.82), Color3.fromRGB(220, 210, 190))
			attach(body.lowerArmL, "BracerL", Vector3.new(0.95, 0.8, 0.95), Vector3.new(0, -0.2, 0), LEATHER, Enum.Material.Wood)
			attach(body.lowerArmR, "BracerR", Vector3.new(0.95, 0.8, 0.95), Vector3.new(0, -0.2, 0), LEATHER, Enum.Material.Wood)
			attach(body.upperTorso, "QuiverStrap", Vector3.new(0.28, 2.1, 1.1), Vector3.new(0, 0.1, 0), Color3.fromRGB(92, 68, 44), Enum.Material.Fabric, 0, 0, math.rad(34))
			attach(body.upperTorso, "QuiverCap", Vector3.new(0.6, 0.14, 0.6), Vector3.new(0.45, 1.12, 0.72), Color3.fromRGB(78, 56, 38), Enum.Material.Wood)
			attach(body.lowerTorso, "PouchL", Vector3.new(0.42, 0.5, 0.36), Vector3.new(-0.62, -0.25, -0.42), LEATHER, Enum.Material.Fabric)
			attach(body.upperLegL, "KneeWrapL", Vector3.new(1.0, 0.32, 1.0), Vector3.new(0, 0.5, 0), Color3.fromRGB(108, 92, 66), Enum.Material.Fabric)
			attach(body.upperLegR, "KneeWrapR", Vector3.new(1.0, 0.32, 1.0), Vector3.new(0, 0.5, 0), Color3.fromRGB(108, 92, 66), Enum.Material.Fabric)
			attach(body.footL, "BootL", Vector3.new(1.0, 0.45, 1.4), Vector3.new(0, 0.02, -0.02), Color3.fromRGB(60, 46, 34), Enum.Material.Fabric)
			attach(body.footR, "BootR", Vector3.new(1.0, 0.45, 1.4), Vector3.new(0, 0.02, -0.02), Color3.fromRGB(60, 46, 34), Enum.Material.Fabric)
			attach(body.handL, "BowGrip", Vector3.new(0.28, 0.7, 0.28), Vector3.new(0, -0.35, -0.35), Color3.fromRGB(60, 44, 30), Enum.Material.Fabric)
		end,
	},
	GoblinShaman = {
		hp = 48,
		speed = 8.5,
		damage = 26,
		reward = 10,
		reach = 4.5,
		scale = 0.9,
		skin = GOBLIN,
		torsoColor = Color3.fromRGB(72, 96, 72),
		legColor = GOBLIN_DARK,
		headColor = GOBLIN,
		material = Enum.Material.Fabric,
		barHeight = 4.3,
		ranged = true,
		boltColor = Color3.fromRGB(150, 255, 130),
		glowColor = Color3.fromRGB(120, 240, 110),
		dress = function(body)
			local attach = body.attach
			local ROBE = Color3.fromRGB(58, 82, 60)
			local TRIM = Color3.fromRGB(122, 170, 108)
			attach(body.upperTorso, "Robe", Vector3.new(2.25, 2.4, 1.25), Vector3.new(0, -0.2, 0), ROBE, Enum.Material.Fabric)
			attach(body.lowerTorso, "RobeHem", Vector3.new(2.1, 1.4, 1.2), Vector3.new(0, -0.5, 0), ROBE, Enum.Material.Fabric)
			attach(body.upperTorso, "Trim", Vector3.new(2.3, 0.18, 1.28), Vector3.new(0, -0.55, 0), TRIM, Enum.Material.Fabric)
			attach(body.head, "Hood", Vector3.new(1.72, 1.0, 1.72), Vector3.new(0, 0.4, 0.02), Color3.fromRGB(44, 66, 46), Enum.Material.Fabric)
			attach(body.head, "EarL", Vector3.new(0.26, 0.7, 0.4), Vector3.new(-0.86, 0.05, 0.05), GOBLIN_DARK, nil, 0, 0, math.rad(20))
			attach(body.head, "EarR", Vector3.new(0.26, 0.7, 0.4), Vector3.new(0.86, 0.05, 0.05), GOBLIN_DARK, nil, 0, 0, math.rad(-20))
			attach(body.head, "EyeL", Vector3.new(0.3, 0.3, 0.12), Vector3.new(-0.32, 0.12, -0.8), Color3.fromRGB(150, 255, 130), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.3, 0.12), Vector3.new(0.32, 0.12, -0.8), Color3.fromRGB(150, 255, 130), Enum.Material.Neon)
			attach(body.head, "Feather", Vector3.new(0.18, 0.9, 0.18), Vector3.new(0.3, 1.05, 0.1), Color3.fromRGB(198, 74, 62), Enum.Material.Fabric, 0, 0, math.rad(18))
			attach(body.upperTorso, "Bone1", Vector3.new(0.22, 0.22, 0.22), Vector3.new(-0.4, 0.5, -0.62), BONE)
			attach(body.upperTorso, "Bone2", Vector3.new(0.22, 0.22, 0.22), Vector3.new(0, 0.35, -0.64), BONE)
			attach(body.upperTorso, "Bone3", Vector3.new(0.22, 0.22, 0.22), Vector3.new(0.4, 0.5, -0.62), BONE)
			local staff = attach(body.handR, "Staff", Vector3.new(0.22, 3.1, 0.22), Vector3.new(0, -0.3, -0.1), WOOD, Enum.Material.Wood)
			attach(staff, "Orb", Vector3.new(0.62, 0.62, 0.62), Vector3.new(0, 2.6, 0), Color3.fromRGB(150, 255, 130), Enum.Material.Neon)
			attach(staff, "OrbHalo", Vector3.new(0.9, 0.14, 0.9), Vector3.new(0, 2.6, 0), Color3.fromRGB(96, 180, 90), Enum.Material.Neon)
		end,
	},
	Orc = {
		hp = 210,
		speed = 7.4,
		damage = 78,
		reward = 22,
		reach = 5.5,
		scale = 1.2,
		skin = Color3.fromRGB(112, 128, 96),
		torsoColor = Color3.fromRGB(112, 128, 96),
		legColor = Color3.fromRGB(88, 100, 76),
		bootColor = Color3.fromRGB(58, 44, 34),
		material = Enum.Material.Slate,
		barHeight = 5.0,
		dress = function(body)
			local attach = body.attach
			local IRON = Color3.fromRGB(104, 108, 116)
			local HIDE = Color3.fromRGB(84, 62, 46)
			attach(body.upperTorso, "ChestPlate", Vector3.new(2.25, 1.7, 1.2), Vector3.new(0, 0.2, 0), IRON, Enum.Material.Metal)
			attach(body.upperTorso, "PlateStud1", Vector3.new(0.24, 0.24, 0.2), Vector3.new(-0.7, 0.6, -0.62), Color3.fromRGB(148, 152, 158), Enum.Material.Metal)
			attach(body.upperTorso, "PlateStud2", Vector3.new(0.24, 0.24, 0.2), Vector3.new(0.7, 0.6, -0.62), Color3.fromRGB(148, 152, 158), Enum.Material.Metal)
			attach(body.lowerTorso, "Kilt", Vector3.new(2.1, 1.0, 1.2), Vector3.new(0, -0.4, 0), HIDE, Enum.Material.Fabric)
			attach(body.head, "Jaw", Vector3.new(1.2, 0.36, 0.5), Vector3.new(0, -0.55, -0.6), Color3.fromRGB(88, 104, 76))
			attach(body.head, "TuskL", Vector3.new(0.22, 0.55, 0.22), Vector3.new(-0.42, -0.6, -0.72), BONE, nil, 0, 0, math.rad(12))
			attach(body.head, "TuskR", Vector3.new(0.22, 0.55, 0.22), Vector3.new(0.42, -0.6, -0.72), BONE, nil, 0, 0, math.rad(-12))
			attach(body.head, "EyeL", Vector3.new(0.28, 0.24, 0.12), Vector3.new(-0.32, 0.16, -0.79), Color3.fromRGB(255, 210, 90), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.28, 0.24, 0.12), Vector3.new(0.32, 0.16, -0.79), Color3.fromRGB(255, 210, 90), Enum.Material.Neon)
			attach(body.head, "Brow", Vector3.new(1.25, 0.18, 0.14), Vector3.new(0, 0.46, -0.78), Color3.fromRGB(88, 104, 76))
			attach(body.head, "Topknot", Vector3.new(0.2, 0.8, 0.2), Vector3.new(0, 1.0, 0.18), Color3.fromRGB(48, 36, 28), Enum.Material.Fabric)
			attach(body.upperArmL, "PauldronL", Vector3.new(1.1, 0.55, 1.1), Vector3.new(0, 0.7, 0), IRON, Enum.Material.Metal)
			attach(body.upperArmR, "PauldronR", Vector3.new(1.1, 0.55, 1.1), Vector3.new(0, 0.7, 0), IRON, Enum.Material.Metal)
			attach(body.footL, "BootL", Vector3.new(1.08, 0.5, 1.42), Vector3.new(0, 0.05, -0.02), Color3.fromRGB(58, 44, 34), Enum.Material.Fabric)
			attach(body.footR, "BootR", Vector3.new(1.08, 0.5, 1.42), Vector3.new(0, 0.05, -0.02), Color3.fromRGB(58, 44, 34), Enum.Material.Fabric)
			local handle = attach(body.handR, "AxeHandle", Vector3.new(0.24, 4.2, 0.24), Vector3.new(0, -0.6, -0.1), WOOD, Enum.Material.Wood)
			local head = attach(handle, "AxeHead", Vector3.new(0.3, 1.3, 1.4), Vector3.new(0, 2.3, -0.85), Color3.fromRGB(158, 162, 170), Enum.Material.Metal)
			attach(head, "AxeEdge", Vector3.new(0.16, 1.15, 0.4), Vector3.new(0, 0, -0.8), Color3.fromRGB(222, 226, 232), Enum.Material.Metal)
		end,
	},
	FrostWraith = {
		hp = 72,
		speed = 8.6,
		damage = 42,
		reward = 12,
		reach = 5,
		scale = 1.05,
		skin = Color3.fromRGB(150, 200, 235),
		torsoColor = Color3.fromRGB(62, 88, 122),
		legColor = Color3.fromRGB(48, 66, 94),
		headColor = Color3.fromRGB(198, 228, 250),
		armColor = Color3.fromRGB(66, 94, 130),
		handColor = Color3.fromRGB(150, 200, 235),
		material = Enum.Material.SmoothPlastic,
		barHeight = 4.6,
		element = "ice",
		ranged = true,
		boltColor = Color3.fromRGB(150, 225, 255),
		glowColor = Color3.fromRGB(150, 220, 255),
		dress = function(body)
			local attach = body.attach
			local FROST = Color3.fromRGB(214, 244, 255)
			local ROBE = Color3.fromRGB(58, 82, 116)
			attach(body.upperTorso, "Robe", Vector3.new(2.3, 2.3, 1.25), Vector3.new(0, -0.15, 0), ROBE, Enum.Material.Fabric)
			attach(body.upperTorso, "RobeCollar", Vector3.new(1.9, 0.35, 1.15), Vector3.new(0, 0.95, 0), Color3.fromRGB(96, 126, 168), Enum.Material.Fabric)
			attach(body.lowerTorso, "RobeHem", Vector3.new(2.2, 1.5, 1.3), Vector3.new(0, -0.55, 0), ROBE, Enum.Material.Fabric)
			attach(body.head, "Hood", Vector3.new(1.7, 1.1, 1.7), Vector3.new(0, 0.35, 0.02), Color3.fromRGB(38, 58, 88), Enum.Material.Fabric)
			attach(body.head, "Face", Vector3.new(1.3, 0.8, 0.3), Vector3.new(0, -0.1, -0.66), Color3.fromRGB(228, 246, 255), Enum.Material.SmoothPlastic)
			attach(body.head, "EyeL", Vector3.new(0.34, 0.34, 0.12), Vector3.new(-0.3, 0.05, -0.82), FROST, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.34, 0.34, 0.12), Vector3.new(0.3, 0.05, -0.82), FROST, Enum.Material.Neon)
			attach(body.upperTorso, "ShardL", Vector3.new(0.22, 0.62, 0.22), Vector3.new(-1.15, 1.2, 0), FROST, Enum.Material.Ice, 0, 0, math.rad(28))
			attach(body.upperTorso, "ShardR", Vector3.new(0.22, 0.62, 0.22), Vector3.new(1.15, 1.2, 0), FROST, Enum.Material.Ice, 0, 0, math.rad(-28))
			attach(body.upperArmL, "SpikeL", Vector3.new(0.5, 0.7, 0.5), Vector3.new(-0.4, 0.7, 0), FROST, Enum.Material.Ice, 0, 0, math.rad(18))
			attach(body.upperArmR, "SpikeR", Vector3.new(0.5, 0.7, 0.5), Vector3.new(0.4, 0.7, 0), FROST, Enum.Material.Ice, 0, 0, math.rad(-18))
			local staff = attach(body.handR, "Staff", Vector3.new(0.24, 3.0, 0.24), Vector3.new(0, -0.9, -0.1), Color3.fromRGB(120, 150, 190), Enum.Material.Wood)
			attach(staff, "Orb", Vector3.new(0.7, 0.7, 0.7), Vector3.new(0, 1.5, 0), FROST, Enum.Material.Neon)
			attach(body.upperTorso, "FrostTrim", Vector3.new(0.9, 0.12, 0.12), Vector3.new(0, -0.5, -0.62), FROST, Enum.Material.Neon)
		end,
	},
	FrostStalker = {
		hp = 58,
		speed = 12.5,
		damage = 32,
		reward = 8,
		reach = 3.6,
		scale = 0.8,
		skin = Color3.fromRGB(176, 206, 230),
		torsoColor = Color3.fromRGB(150, 180, 208),
		legColor = Color3.fromRGB(126, 156, 186),
		headColor = Color3.fromRGB(190, 218, 240),
		armColor = Color3.fromRGB(126, 156, 186),
		material = Enum.Material.SmoothPlastic,
		barHeight = 3.6,
		element = "ice",
		glowColor = Color3.fromRGB(140, 220, 255),
		dress = function(body)
			local attach = body.attach
			local FUR = Color3.fromRGB(96, 120, 146)
			local ICE = Color3.fromRGB(210, 240, 255)
			attach(body.upperTorso, "Mane", Vector3.new(2.5, 0.9, 1.5), Vector3.new(0, 0.85, 0.1), FUR, Enum.Material.Fabric)
			attach(body.upperTorso, "Hump", Vector3.new(1.9, 1.1, 1.2), Vector3.new(0, 0.95, 0.45), FUR, Enum.Material.Fabric)
			attach(body.upperTorso, "ManeSpike1", Vector3.new(0.24, 0.7, 0.24), Vector3.new(-0.7, 1.3, 0.1), ICE, Enum.Material.Ice, 0, 0, math.rad(22))
			attach(body.upperTorso, "ManeSpike2", Vector3.new(0.24, 0.7, 0.24), Vector3.new(0, 1.35, 0.1), ICE, Enum.Material.Ice)
			attach(body.upperTorso, "ManeSpike3", Vector3.new(0.24, 0.7, 0.24), Vector3.new(0.7, 1.3, 0.1), ICE, Enum.Material.Ice, 0, 0, math.rad(-22))
			attach(body.head, "Snout", Vector3.new(0.7, 0.62, 0.8), Vector3.new(0, -0.18, -0.95), Color3.fromRGB(160, 190, 216))
			attach(body.head, "Nose", Vector3.new(0.3, 0.24, 0.2), Vector3.new(0, -0.08, -1.36), Color3.fromRGB(48, 52, 62))
			attach(body.head, "EarL", Vector3.new(0.3, 0.85, 0.34), Vector3.new(-0.55, 0.95, 0), Color3.fromRGB(126, 156, 186), nil, 0, 0, math.rad(16))
			attach(body.head, "EarR", Vector3.new(0.3, 0.85, 0.34), Vector3.new(0.55, 0.95, 0), Color3.fromRGB(126, 156, 186), nil, 0, 0, math.rad(-16))
			attach(body.head, "EyeL", Vector3.new(0.24, 0.2, 0.12), Vector3.new(-0.3, 0.12, -0.78), ICE, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.24, 0.2, 0.12), Vector3.new(0.3, 0.12, -0.78), ICE, Enum.Material.Neon)
			attach(body.head, "FangL", Vector3.new(0.14, 0.34, 0.14), Vector3.new(-0.22, -0.4, -1.05), Color3.fromRGB(248, 250, 252))
			attach(body.head, "FangR", Vector3.new(0.14, 0.34, 0.14), Vector3.new(0.22, -0.4, -1.05), Color3.fromRGB(248, 250, 252))
			attach(body.lowerTorso, "Tail", Vector3.new(0.3, 0.3, 1.8), Vector3.new(0, 0.2, 0.9), FUR, Enum.Material.Fabric, math.rad(-24), 0, 0)
			attach(body.lowerTorso, "TailTip", Vector3.new(0.34, 0.34, 0.5), Vector3.new(0, 0.62, 1.72), ICE, Enum.Material.Ice, math.rad(-24), 0, 0)
			attach(body.handL, "ClawsL", Vector3.new(0.6, 0.2, 0.5), Vector3.new(0, -0.3, -0.3), ICE, Enum.Material.Ice)
			attach(body.handR, "ClawsR", Vector3.new(0.6, 0.2, 0.5), Vector3.new(0, -0.3, -0.3), ICE, Enum.Material.Ice)
		end,
	},
	FrostArcher = {
		hp = 62,
		speed = 7.4,
		damage = 40,
		reward = 11,
		reach = 4.6,
		scale = 1.0,
		skin = BONE,
		torsoColor = Color3.fromRGB(86, 112, 140),
		legColor = BONE_DARK,
		headColor = BONE,
		armColor = BONE,
		material = Enum.Material.Slate,
		barHeight = 4.7,
		element = "ice",
		ranged = true,
		boltColor = Color3.fromRGB(160, 230, 255),
		glowColor = Color3.fromRGB(150, 220, 255),
		dress = function(body)
			local attach = body.attach
			local ICE = Color3.fromRGB(196, 232, 255)
			local CLOTH_DARK = Color3.fromRGB(56, 78, 104)
			attach(body.upperTorso, "Tunic", Vector3.new(2.2, 1.9, 1.15), Vector3.new(0, -0.05, 0), CLOTH_DARK, Enum.Material.Fabric)
			attach(body.upperTorso, "FrostTrim", Vector3.new(2.26, 0.2, 1.2), Vector3.new(0, -0.85, 0), ICE, Enum.Material.Neon)
			for i = 1, 3 do
				attach(body.upperTorso, "Rib" .. i, Vector3.new(2.0, 0.16, 0.16), Vector3.new(0, 0.55 - (i - 1) * 0.42, -0.58), BONE_DARK)
			end
			attach(body.head, "Hood", Vector3.new(1.68, 0.95, 1.68), Vector3.new(0, 0.42, 0.03), CLOTH_DARK, Enum.Material.Fabric)
			attach(body.head, "HoodBrim", Vector3.new(1.5, 0.22, 0.4), Vector3.new(0, 0.55, -0.72), CLOTH_DARK, Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.3, 0.14), Vector3.new(-0.32, 0.16, -0.78), ICE, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.3, 0.14), Vector3.new(0.32, 0.16, -0.78), ICE, Enum.Material.Neon)
			attach(body.head, "Jaw", Vector3.new(0.9, 0.24, 0.55), Vector3.new(0, -0.52, -0.35), BONE_DARK)
			attach(body.head, "HoodShard", Vector3.new(0.2, 0.7, 0.2), Vector3.new(0, 1.1, 0.1), ICE, Enum.Material.Ice)
			attach(body.upperTorso, "Quiver", Vector3.new(0.55, 1.6, 0.55), Vector3.new(0.45, 0.35, 0.72), Color3.fromRGB(64, 84, 110), Enum.Material.Wood, math.rad(12))
			attach(body.upperArmL, "BracerL", Vector3.new(0.95, 0.7, 0.95), Vector3.new(0, -0.2, 0), ICE, Enum.Material.Ice)
			attach(body.upperArmR, "BracerR", Vector3.new(0.95, 0.7, 0.95), Vector3.new(0, -0.2, 0), ICE, Enum.Material.Ice)
			attach(body.handL, "Bow", Vector3.new(0.16, 2.8, 0.16), Vector3.new(0, -0.35, -0.35), Color3.fromRGB(150, 190, 220), Enum.Material.Ice)
			attach(body.handL, "BowString", Vector3.new(0.05, 2.6, 0.05), Vector3.new(0, -0.35, -0.12), ICE, Enum.Material.Neon)
		end,
	},
	FrostKnight = {
		hp = 200,
		speed = 6.0,
		damage = 74,
		reward = 20,
		reach = 5.8,
		scale = 1.15,
		skin = Color3.fromRGB(150, 178, 204),
		torsoColor = Color3.fromRGB(122, 150, 178),
		legColor = Color3.fromRGB(96, 124, 152),
		headColor = Color3.fromRGB(170, 198, 222),
		bootColor = Color3.fromRGB(72, 96, 122),
		material = Enum.Material.Metal,
		barHeight = 5.1,
		element = "ice",
		glowColor = Color3.fromRGB(120, 210, 255),
		dress = function(body)
			local attach = body.attach
			local PLATE = Color3.fromRGB(150, 182, 212)
			local DEEP = Color3.fromRGB(78, 108, 140)
			local ICE = Color3.fromRGB(206, 240, 255)
			attach(body.upperTorso, "Breastplate", Vector3.new(2.25, 1.55, 1.2), Vector3.new(0, 0.15, 0), PLATE, Enum.Material.Metal)
			attach(body.upperTorso, "Gorget", Vector3.new(1.5, 0.34, 1.1), Vector3.new(0, 1.0, 0), DEEP, Enum.Material.Metal)
			attach(body.upperTorso, "FrostEmblem", Vector3.new(0.5, 0.7, 0.14), Vector3.new(0, 0.2, -0.63), ICE, Enum.Material.Neon)
			attach(body.upperTorso, "Cape", Vector3.new(2.2, 2.6, 0.14), Vector3.new(0, -0.35, 0.64), Color3.fromRGB(46, 66, 92), Enum.Material.Fabric)
			attach(body.upperArmL, "PauldronL", Vector3.new(1.1, 0.5, 1.15), Vector3.new(0, 1.0, 0), DEEP, Enum.Material.Metal)
			attach(body.upperArmR, "PauldronR", Vector3.new(1.1, 0.5, 1.15), Vector3.new(0, 1.0, 0), DEEP, Enum.Material.Metal)
			attach(body.upperArmL, "PauldronIceL", Vector3.new(0.26, 1.0, 0.26), Vector3.new(-0.4, 1.35, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(26))
			attach(body.upperArmR, "PauldronIceR", Vector3.new(0.26, 1.0, 0.26), Vector3.new(0.4, 1.35, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(-26))
			attach(body.head, "Helmet", Vector3.new(1.68, 1.45, 1.68), Vector3.new(0, 0.08, 0), PLATE, Enum.Material.Metal)
			attach(body.head, "Visor", Vector3.new(1.15, 0.2, 0.14), Vector3.new(0, 0.1, -0.84), Color3.fromRGB(18, 40, 62), Enum.Material.Neon)
			attach(body.head, "Crown", Vector3.new(0.24, 0.8, 0.24), Vector3.new(0, 0.95, 0), ICE, Enum.Material.Ice)
			attach(body.head, "CrownL", Vector3.new(0.2, 0.7, 0.2), Vector3.new(-0.45, 0.95, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(24))
			attach(body.head, "CrownR", Vector3.new(0.2, 0.7, 0.2), Vector3.new(0.45, 0.95, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(-24))
			attach(body.footL, "SabatonL", Vector3.new(1.12, 0.55, 1.44), Vector3.new(0, 0.03, -0.02), DEEP, Enum.Material.Metal)
			attach(body.footR, "SabatonR", Vector3.new(1.12, 0.55, 1.44), Vector3.new(0, 0.03, -0.02), DEEP, Enum.Material.Metal)
			attach(body.handL, "Shield", Vector3.new(1.9, 2.3, 0.26), Vector3.new(0, -0.2, -0.45), PLATE, Enum.Material.Metal)
			attach(body.handL, "ShieldRune", Vector3.new(0.5, 1.3, 0.14), Vector3.new(0, -0.2, -0.62), ICE, Enum.Material.Neon)
			local blade = attach(body.handR, "IceBlade", Vector3.new(0.26, 3.0, 0.5), Vector3.new(0, -1.3, -0.1), ICE, Enum.Material.Ice)
			attach(blade, "BladeCore", Vector3.new(0.12, 2.8, 0.2), Vector3.new(0, 0, -0.3), Color3.fromRGB(120, 220, 255), Enum.Material.Neon)
		end,
	},
	IceGolem = {
		hp = 520,
		speed = 4.6,
		damage = 125,
		reward = 45,
		reach = 7.0,
		scale = 1.85,
		skin = Color3.fromRGB(150, 196, 226),
		torsoColor = Color3.fromRGB(126, 172, 206),
		legColor = Color3.fromRGB(104, 146, 180),
		headColor = Color3.fromRGB(168, 210, 236),
		material = Enum.Material.Ice,
		barHeight = 5.2,
		element = "ice",
		glowColor = Color3.fromRGB(120, 210, 255),
		glowRange = 26,
		glowBrightness = 1.3,
		dress = function(body)
			local attach = body.attach
			local ICE = Color3.fromRGB(196, 232, 255)
			local DEEP = Color3.fromRGB(96, 150, 196)
			attach(body.upperTorso, "Plate", Vector3.new(2.4, 1.9, 1.3), Vector3.new(0, 0.15, 0), DEEP, Enum.Material.Ice)
			attach(body.upperTorso, "Core", Vector3.new(0.85, 0.85, 0.4), Vector3.new(0, 0.25, -0.68), ICE, Enum.Material.Neon)
			attach(body.upperTorso, "CoreRing", Vector3.new(1.25, 1.25, 0.2), Vector3.new(0, 0.25, -0.62), DEEP, Enum.Material.Ice)
			for i = 1, 3 do
				local a = (i / 3) * math.pi * 2
				local off = Vector3.new(math.cos(a) * 0.62, 0.95, math.sin(a) * 0.62)
				attach(body.upperTorso, "Spike" .. i, Vector3.new(0.34, 0.9, 0.34), off, ICE, Enum.Material.Ice, 0, 0, math.rad(math.cos(a) * 20))
			end
			attach(body.head, "Brow", Vector3.new(1.4, 0.3, 0.3), Vector3.new(0, 0.35, -0.7), DEEP, Enum.Material.Ice)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.22, 0.14), Vector3.new(-0.34, 0.12, -0.79), ICE, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.22, 0.14), Vector3.new(0.34, 0.12, -0.79), ICE, Enum.Material.Neon)
			attach(body.head, "CrownL", Vector3.new(0.24, 0.55, 0.24), Vector3.new(-0.5, 0.95, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(30))
			attach(body.head, "CrownR", Vector3.new(0.24, 0.55, 0.24), Vector3.new(0.5, 0.95, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(-30))
			attach(body.lowerTorso, "Skirt", Vector3.new(2.2, 1.3, 1.35), Vector3.new(0, -0.5, 0), DEEP, Enum.Material.Ice)
			attach(body.upperArmL, "FistL", Vector3.new(1.25, 1.1, 1.25), Vector3.new(0, -0.9, 0), ICE, Enum.Material.Ice)
			attach(body.upperArmR, "FistR", Vector3.new(1.25, 1.1, 1.25), Vector3.new(0, -0.9, 0), ICE, Enum.Material.Ice)
			attach(body.upperArmL, "ShardL", Vector3.new(0.3, 1.1, 0.3), Vector3.new(-0.55, 0.6, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(24))
			attach(body.upperArmR, "ShardR", Vector3.new(0.3, 1.1, 0.3), Vector3.new(0.55, 0.6, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(-24))
			-- silhouette from behind: a ridge of ice along the spine
			for i = 1, 3 do
				attach(body.upperTorso, "BackSpike" .. i, Vector3.new(0.42, 1.15, 0.42), Vector3.new((i - 2) * 0.62, 1.0, 0.68), ICE, Enum.Material.Ice, math.rad(-20), 0, 0)
			end
			attach(body.head, "Jaw", Vector3.new(1.1, 0.4, 0.5), Vector3.new(0, -0.55, -0.55), DEEP, Enum.Material.Ice)
			attach(body.head, "JawFangL", Vector3.new(0.2, 0.45, 0.2), Vector3.new(-0.34, -0.6, -0.72), ICE, Enum.Material.Ice)
			attach(body.head, "JawFangR", Vector3.new(0.2, 0.45, 0.2), Vector3.new(0.34, -0.6, -0.72), ICE, Enum.Material.Ice)
		end,
	},
	HellHound = {
		hp = 140,
		speed = 13.5,
		damage = 34,
		reward = 14,
		reach = 6.0,
		scale = 1.3,
		beast = true, -- quadruped rig, built by buildBeastBody
		stand = 2.9, -- root height above the soles
		skin = Color3.fromRGB(92, 82, 88),
		legColor = Color3.fromRGB(58, 50, 58),
		glowColor = Color3.fromRGB(255, 96, 40),
		fireball = { cooldown = 3.4, range = 26, damage = 30, speed = 44 },
		material = Enum.Material.Slate,
		barHeight = 4.4,
		element = "fire",
	},
	SoulWisp = {
		hp = 95,
		speed = 7.5,
		damage = 42,
		reward = 12,
		reach = 5.5,
		scale = 1.0,
		skin = Color3.fromRGB(52, 74, 82),
		torsoColor = Color3.fromRGB(48, 68, 76),
		legColor = Color3.fromRGB(40, 58, 66),
		ranged = true,
		boltColor = Color3.fromRGB(120, 255, 170),
		material = Enum.Material.Fabric,
		barHeight = 4.6,
		float = 0.9, -- hovers: the body is lifted off the ground and the legs are hidden
		dress = function(body)
			local attach = body.attach
			local ROBE = Color3.fromRGB(44, 68, 76)
			local GHOST = Color3.fromRGB(150, 255, 225)
			local VOID = Color3.fromRGB(10, 16, 20)

			-- it has no legs: a spirit. Hide the rig's legs and let the robe taper away.
			for _, part in ipairs({ body.upperLegL, body.upperLegR, body.lowerLegL, body.lowerLegR, body.footL, body.footR }) do
				part.Transparency = 1
			end

			-- three robe tiers, each fainter and narrower, so it fades out under itself
			attach(body.upperTorso, "Robe", Vector3.new(2.1, 2.0, 1.35), Vector3.new(0, -0.45, 0), ROBE, Enum.Material.Fabric)
			local tierA = attach(body.lowerTorso, "RobeTailA", Vector3.new(1.7, 1.2, 1.15), Vector3.new(0, -0.7, 0), ROBE, Enum.Material.Fabric)
			tierA.Transparency = 0.1
			local tierB = attach(body.lowerTorso, "RobeTailB", Vector3.new(1.15, 1.1, 0.85), Vector3.new(0, -1.55, 0), ROBE, Enum.Material.Fabric)
			tierB.Transparency = 0.35
			local tierC = attach(body.lowerTorso, "RobeTailC", Vector3.new(0.7, 1.0, 0.55), Vector3.new(0, -2.35, 0), ROBE, Enum.Material.Fabric)
			tierC.Transparency = 0.6

			-- tattered strips off the hem, uneven on purpose
			for i = 1, 5 do
				local a = (i / 5) * math.pi * 2
				local strip = attach(body.lowerTorso, "Tatter", Vector3.new(0.22, 1.1, 0.22), Vector3.new(math.cos(a) * 0.65, -2.9, math.sin(a) * 0.55), ROBE, Enum.Material.Fabric, math.rad(math.sin(a) * 10), 0, math.rad(math.cos(a) * 8))
				strip.Transparency = 0.45
			end

			-- hood with a hole in it instead of a face
			attach(body.head, "Hood", Vector3.new(1.6, 1.68, 1.6), Vector3.new(0, 0.12, 0.06), ROBE, Enum.Material.Fabric)
			local hoodPoint = attach(body.head, "HoodPoint", Vector3.new(0.5, 0.55, 0.5), Vector3.new(0, 0.95, 0.25), ROBE, Enum.Material.Fabric, math.rad(-24), 0, 0)
			hoodPoint.Transparency = 0.15
			attach(body.head, "FaceVoid", Vector3.new(1.3, 1.28, 0.28), Vector3.new(0, 0.06, -0.72), VOID, Enum.Material.Slate)
			attach(body.head, "EyeL", Vector3.new(0.24, 0.22, 0.12), Vector3.new(-0.28, 0.06, -0.84), GHOST, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.24, 0.22, 0.12), Vector3.new(0.28, 0.06, -0.84), GHOST, Enum.Material.Neon)

			-- a burning core where a heart would be
			attach(body.upperTorso, "Core", Vector3.new(0.62, 0.62, 0.3), Vector3.new(0, 0.1, -0.74), GHOST, Enum.Material.Neon)
			attach(body.upperTorso, "CoreHalo", Vector3.new(1.0, 1.0, 0.16), Vector3.new(0, 0.1, -0.68), Color3.fromRGB(52, 120, 92), Enum.Material.Neon)

			-- three motes circling the shoulders
			for i = 1, 3 do
				local a = (i / 3) * math.pi * 2
				local mote = attach(body.upperTorso, "Mote", Vector3.new(0.34, 0.34, 0.34), Vector3.new(math.cos(a) * 1.05, 1.0, math.sin(a) * 0.9), GHOST, Enum.Material.Neon)
				mote.Shape = Enum.PartType.Ball
			end

			-- long ragged sleeves, hands glowing at the ends
			local sleeveL = attach(body.upperArmL, "SleeveL", Vector3.new(1.15, 2.4, 1.15), Vector3.new(0, -0.7, 0), ROBE, Enum.Material.Fabric)
			sleeveL.Transparency = 0.2
			local sleeveR = attach(body.upperArmR, "SleeveR", Vector3.new(1.15, 2.4, 1.15), Vector3.new(0, -0.7, 0), ROBE, Enum.Material.Fabric)
			sleeveR.Transparency = 0.2
			attach(body.handL, "HandGlowL", Vector3.new(0.5, 0.5, 0.5), Vector3.new(0, -0.15, 0), GHOST, Enum.Material.Neon)
			attach(body.handR, "HandGlowR", Vector3.new(0.5, 0.5, 0.5), Vector3.new(0, -0.15, 0), GHOST, Enum.Material.Neon)

			-- soul motes drifting up off the robe
			addMotes(body.upperTorso, GHOST, Color3.fromRGB(70, 180, 150), 14)
		end,
	},
	GraveChanter = {
		hp = 170,
		speed = 6.2,
		damage = 18,
		reward = 22,
		reach = 5,
		scale = 1.05,
		skin = BONE,
		torsoColor = BONE,
		legColor = BONE_DARK,
		material = Enum.Material.Slate,
		barHeight = 4.6,
		support = true,
		healRange = 32,
		healCooldown = 2.6,
		healShare = 0.2, -- fraction of the target's max HP restored per cast
		dress = function(body)
			local attach = body.attach
			local ROBE = Color3.fromRGB(206, 202, 194)
			local GOLD = Color3.fromRGB(232, 196, 100)
			local SOUL = Color3.fromRGB(130, 255, 180)
			-- bones under the vestments
			for i = 1, 4 do
				attach(body.upperTorso, "Rib", Vector3.new(2.0, 0.16, 0.18), Vector3.new(0, 0.7 - (i - 1) * 0.34, -0.56), BONE_DARK)
			end
			-- long white vestment with a gold band and a stole
			attach(body.upperTorso, "Vestment", Vector3.new(2.2, 2.5, 1.25), Vector3.new(0, -0.35, 0), ROBE, Enum.Material.Fabric)
			attach(body.upperTorso, "VestmentBand", Vector3.new(2.26, 0.22, 1.31), Vector3.new(0, -0.55, 0), GOLD, Enum.Material.Fabric)
			attach(body.upperTorso, "StoleL", Vector3.new(0.26, 2.2, 0.16), Vector3.new(-0.45, 0.1, -0.66), Color3.fromRGB(140, 60, 70), Enum.Material.Fabric)
			attach(body.upperTorso, "StoleR", Vector3.new(0.26, 2.2, 0.16), Vector3.new(0.45, 0.1, -0.66), Color3.fromRGB(140, 60, 70), Enum.Material.Fabric)
			attach(body.upperTorso, "Pectoral", Vector3.new(0.5, 0.5, 0.2), Vector3.new(0, 0.55, -0.68), GOLD, Enum.Material.Metal)
			attach(body.upperTorso, "PectoralGem", Vector3.new(0.26, 0.26, 0.14), Vector3.new(0, 0.55, -0.8), SOUL, Enum.Material.Neon)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.9, 2.1, 1.3), Vector3.new(0, -1.05, 0), ROBE, Enum.Material.Fabric)
			attach(body.lowerTorso, "SkirtHem", Vector3.new(1.96, 0.2, 1.36), Vector3.new(0, -2.05, 0), GOLD, Enum.Material.Fabric)
			-- mitre: lower and narrower, so the skull underneath stays visible
			attach(body.head, "MitreBand", Vector3.new(1.55, 0.28, 1.55), Vector3.new(0, 0.8, 0), GOLD, Enum.Material.Fabric)
			attach(body.head, "Mitre", Vector3.new(1.1, 1.0, 1.1), Vector3.new(0, 1.45, 0), ROBE, Enum.Material.Fabric)
			attach(body.head, "MitreFinial", Vector3.new(0.26, 0.36, 0.26), Vector3.new(0, 2.05, 0), GOLD, Enum.Material.Metal)
			attach(body.head, "MitreCross", Vector3.new(0.6, 0.15, 0.15), Vector3.new(0, 1.62, -0.6), GOLD, Enum.Material.Metal)
			attach(body.head, "MitreCrossV", Vector3.new(0.15, 0.52, 0.15), Vector3.new(0, 1.62, -0.6), GOLD, Enum.Material.Metal)

			-- an actual skull: recessed sockets, nasal cavity, cheekbones, teeth
			local SOCKET = Color3.fromRGB(24, 22, 20)
			for _, side in ipairs({ -1, 1 }) do
				attach(body.head, "Socket", Vector3.new(0.44, 0.38, 0.14), Vector3.new(0.32 * side, 0.14, -0.75), SOCKET, Enum.Material.Slate)
				attach(body.head, "Pupil", Vector3.new(0.18, 0.15, 0.1), Vector3.new(0.32 * side, 0.13, -0.84), SOUL, Enum.Material.Neon)
				attach(body.head, "Cheek", Vector3.new(0.2, 0.34, 0.18), Vector3.new(0.52 * side, -0.28, -0.66), BONE_DARK, Enum.Material.Slate)
			end
			attach(body.head, "Nasal", Vector3.new(0.22, 0.3, 0.12), Vector3.new(0, -0.18, -0.78), SOCKET, Enum.Material.Slate)
			attach(body.head, "Brow", Vector3.new(1.2, 0.12, 0.16), Vector3.new(0, 0.45, -0.76), BONE_DARK, Enum.Material.Slate)
			attach(body.head, "Jaw", Vector3.new(0.95, 0.3, 0.7), Vector3.new(0, -0.72, -0.35), BONE, Enum.Material.Slate)
			for i = 1, 5 do
				attach(body.head, "Tooth", Vector3.new(0.15, 0.22, 0.12), Vector3.new(-0.34 + (i - 1) * 0.17, -0.66, -0.72), Color3.fromRGB(240, 238, 228), Enum.Material.Slate)
			end
			-- staff with a soul orb
			local haft = attach(body.handR, "StaffHaft", Vector3.new(0.24, 5.6, 0.24), Vector3.new(0, -1.2, -0.2), Color3.fromRGB(96, 74, 52), Enum.Material.Wood)
			local orb = attach(haft, "StaffOrb", Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, 3.0, 0), SOUL, Enum.Material.Neon)
			orb.Shape = Enum.PartType.Ball
			attach(haft, "OrbRingA", Vector3.new(1.35, 0.14, 1.35), Vector3.new(0, 3.0, 0), GOLD, Enum.Material.Metal)
			attach(haft, "OrbRingB", Vector3.new(1.35, 0.14, 1.35), Vector3.new(0, 3.0, 0), GOLD, Enum.Material.Metal, 0, math.rad(90), 0)
			attach(haft, "StaffSpike", Vector3.new(0.2, 0.9, 0.2), Vector3.new(0, -4.0, 0), GOLD, Enum.Material.Metal)
			-- chains from the free hand
			attach(body.handL, "Chain", Vector3.new(0.16, 1.1, 0.16), Vector3.new(0, -0.7, 0), Color3.fromRGB(140, 146, 158), Enum.Material.Metal)
		end,
	},
	BoneLegionnaire = {
		hp = 200,
		speed = 7,
		damage = 65,
		reward = 18,
		reach = 5.5,
		scale = 1.1,
		skin = BONE,
		torsoColor = BONE,
		legColor = BONE_DARK,
		material = Enum.Material.Slate,
		barHeight = 4.4,
		dress = function(body)
			local attach = body.attach
			local IRON = Color3.fromRGB(96, 92, 104)
			local SOUL = Color3.fromRGB(120, 255, 170)
			for i = 1, 4 do
				attach(body.upperTorso, "Rib", Vector3.new(2.0, 0.16, 0.18), Vector3.new(0, 0.7 - (i - 1) * 0.34, -0.56), BONE_DARK)
			end
			attach(body.head, "Helm", Vector3.new(1.75, 0.95, 1.75), Vector3.new(0, 0.72, 0), IRON, Enum.Material.Metal)
			attach(body.head, "Crest", Vector3.new(0.2, 0.9, 1.1), Vector3.new(0, 1.35, 0.1), Color3.fromRGB(200, 60, 70), Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.26, 0.2, 0.12), Vector3.new(-0.3, 0.12, -0.8), SOUL, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.26, 0.2, 0.12), Vector3.new(0.3, 0.12, -0.8), SOUL, Enum.Material.Neon)
			attach(body.upperArmL, "Shield", Vector3.new(0.35, 2.8, 2.3), Vector3.new(-0.7, 0, -0.25), IRON, Enum.Material.Metal)
			attach(body.upperArmL, "ShieldBoss", Vector3.new(0.45, 0.4, 0.4), Vector3.new(-0.7, 0, -0.25), Color3.fromRGB(232, 196, 100), Enum.Material.Metal)
			attach(body.handR, "Blade", Vector3.new(0.24, 3.4, 0.55), Vector3.new(0, -1.7, -0.3), Color3.fromRGB(200, 206, 216), Enum.Material.Metal)
			attach(body.handR, "BladeHilt", Vector3.new(0.9, 0.25, 0.4), Vector3.new(0, -0.2, -0.3), Color3.fromRGB(232, 196, 100), Enum.Material.Metal)
		end,
	},
	Reaper = {
		hp = 420,
		speed = 6,
		damage = 95,
		reward = 30,
		reach = 6.5,
		scale = 1.4,
		skin = Color3.fromRGB(64, 58, 78),
		torsoColor = Color3.fromRGB(74, 66, 90),
		legColor = Color3.fromRGB(48, 44, 58),
		material = Enum.Material.Fabric,
		barHeight = 4.8,
		dress = function(body)
			local attach = body.attach
			local CLOAK = Color3.fromRGB(74, 66, 90)
			local TRIM = Color3.fromRGB(104, 92, 126)
			local SOUL = Color3.fromRGB(120, 255, 170)
			attach(body.upperTorso, "Cloak", Vector3.new(2.45, 2.6, 1.55), Vector3.new(0, -0.4, 0.05), CLOAK, Enum.Material.Fabric)
			attach(body.upperTorso, "CloakTrim", Vector3.new(2.5, 0.22, 1.6), Vector3.new(0, -1.55, 0.05), TRIM, Enum.Material.Fabric)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.95, 2.4, 1.45), Vector3.new(0, -1.2, 0), CLOAK, Enum.Material.Fabric)
			attach(body.head, "Hood", Vector3.new(2.0, 1.95, 1.95), Vector3.new(0, 0.1, 0.08), CLOAK, Enum.Material.Fabric)
			attach(body.head, "Face", Vector3.new(1.15, 1.05, 0.22), Vector3.new(0, 0.02, -0.82), Color3.fromRGB(14, 12, 18), Enum.Material.Slate)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.26, 0.12), Vector3.new(-0.29, 0.08, -0.92), SOUL, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.26, 0.12), Vector3.new(0.29, 0.08, -0.92), SOUL, Enum.Material.Neon)
			for _, side in ipairs({ -1, 1 }) do
				attach(body.upperTorso, "Spike", Vector3.new(0.34, 1.2, 0.34), Vector3.new(1.2 * side, 1.05, 0.1), TRIM, Enum.Material.Slate, 0, 0, math.rad(-18 * side))
				attach(body.upperArmL, "CuffL", Vector3.new(1.25, 0.3, 1.25), Vector3.new(0, -0.55, 0), TRIM, Enum.Material.Fabric)
			end
			local haft = attach(body.handR, "ScytheHaft", Vector3.new(0.3, 6.0, 0.3), Vector3.new(0, -1.4, -0.35), Color3.fromRGB(74, 56, 44), Enum.Material.Wood)
			local blade = attach(haft, "ScytheBlade", Vector3.new(0.22, 0.5, 3.2), Vector3.new(0, -3.0, -1.4), Color3.fromRGB(214, 220, 230), Enum.Material.Metal, 0, 0, math.rad(-8))
			attach(blade, "ScytheEdge", Vector3.new(0.26, 0.22, 3.1), Vector3.new(0, -0.3, 0), SOUL, Enum.Material.Neon)
			attach(haft, "ScytheSpike", Vector3.new(0.3, 1.4, 0.3), Vector3.new(0, 3.2, 0), Color3.fromRGB(160, 166, 178), Enum.Material.Metal)
		end,
	},
	IceWarden = {
		hp = 2800,
		speed = 6.5,
		damage = 110,
		reward = 240,
		reach = 7,
		scale = 2.0,
		skin = Color3.fromRGB(178, 214, 240),
		torsoColor = Color3.fromRGB(196, 228, 250),
		legColor = Color3.fromRGB(140, 180, 212),
		material = Enum.Material.Ice,
		barHeight = 4.8,
		element = "ice",
		boss = true,
		bossType = "warden",
		blind = true, -- it does not see at all: it hunts by sound
		hearing = 80, -- studs, multiplied by how loud you are
		displayName = "Ice Warden",
		dress = function(body)
			local attach = body.attach
			local ICE = Color3.fromRGB(196, 232, 255)
			local DEEP = Color3.fromRGB(126, 186, 224)
			local GLOW = Color3.fromRGB(150, 230, 255)
			for _, side in ipairs({ -1, 1 }) do
				local pad = attach(body.upperTorso, "Pauldron", Vector3.new(1.6, 1.1, 1.6), Vector3.new(1.3 * side, 0.9, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(-12 * side))
				attach(pad, "PauldronSpike", Vector3.new(0.4, 1.2, 0.4), Vector3.new(0.25 * side, 0.8, 0), ICE, Enum.Material.Ice, 0, 0, math.rad(16 * side))
			end
			attach(body.upperTorso, "ChestPlate", Vector3.new(2.2, 1.6, 0.45), Vector3.new(0, 0.15, -0.68), ICE, Enum.Material.Ice)
			attach(body.upperTorso, "Core", Vector3.new(0.46, 0.46, 0.22), Vector3.new(0, 0.1, -0.92), GLOW, Enum.Material.Neon)
			attach(body.head, "Blindfold", Vector3.new(1.7, 0.46, 0.22), Vector3.new(0, 0.16, -0.78), DEEP, Enum.Material.Fabric)
			attach(body.head, "BlindfoldRune", Vector3.new(0.26, 0.26, 0.12), Vector3.new(0, 0.16, -0.9), GLOW, Enum.Material.Neon)
			for i = 1, 5 do
				local t = (i - 3) / 2
				attach(body.head, "Crown", Vector3.new(0.32, 1.0, 0.32), Vector3.new(t * 0.62, 0.95, 0.1), ICE, Enum.Material.Ice, math.rad(-8), 0, math.rad(-t * 18))
			end
			attach(body.head, "Jaw", Vector3.new(1.2, 0.5, 0.6), Vector3.new(0, -0.55, -0.5), DEEP, Enum.Material.Ice)
			for i = 1, 4 do
				attach(body.head, "Beard", Vector3.new(0.2, 0.55, 0.2), Vector3.new(-0.45 + (i - 1) * 0.3, -0.85, -0.35), ICE, Enum.Material.Ice)
			end
			for i = 1, 4 do
				attach(body.upperTorso, "SpineRidge", Vector3.new(0.36, 0.9 - i * 0.12, 0.36), Vector3.new(0, 0.9 - i * 0.35, 0.66), ICE, Enum.Material.Ice, math.rad(-16), 0, 0)
			end
			attach(body.upperTorso, "Cape", Vector3.new(2.4, 3.4, 0.25), Vector3.new(0, -0.9, 0.78), DEEP, Enum.Material.Fabric)
			attach(body.upperTorso, "CapeTatter", Vector3.new(1.4, 1.2, 0.2), Vector3.new(0.4, -2.4, 0.8), DEEP, Enum.Material.Fabric)
			local haft = attach(body.handR, "Haft", Vector3.new(0.55, 3.4, 0.55), Vector3.new(0, -1.6, 0), WOOD, Enum.Material.Wood)
			local hammer = attach(haft, "HammerHead", Vector3.new(1.8, 1.7, 3.2), Vector3.new(0, -1.9, 0), ICE, Enum.Material.Ice)
			attach(hammer, "HammerCore", Vector3.new(1.9, 0.55, 1.1), Vector3.new(0, 0, 0), GLOW, Enum.Material.Neon)
			for _, side in ipairs({ -1, 1 }) do
				attach(hammer, "HammerSpike", Vector3.new(0.4, 0.8, 0.4), Vector3.new(0, 0.9 * side, 0), ICE, Enum.Material.Ice)
			end
			attach(body.upperArmL, "ArmBandL", Vector3.new(1.25, 0.4, 1.25), Vector3.new(0, 0.45, 0), DEEP, Enum.Material.Ice)
			attach(body.upperArmR, "ArmBandR", Vector3.new(1.25, 0.4, 1.25), Vector3.new(0, 0.45, 0), DEEP, Enum.Material.Ice)
			attach(body.footL, "FrostClawL", Vector3.new(0.9, 0.5, 0.6), Vector3.new(0, -0.1, -0.75), ICE, Enum.Material.Ice)
			attach(body.footR, "FrostClawR", Vector3.new(0.9, 0.5, 0.6), Vector3.new(0, -0.1, -0.75), ICE, Enum.Material.Ice)
		end,
	},
	WindStalker = {
		hp = 120,
		speed = 14,
		damage = 30,
		reward = 14,
		reach = 5,
		scale = 1.0,
		skin = Color3.fromRGB(176, 194, 214),
		torsoColor = Color3.fromRGB(196, 210, 228),
		legColor = Color3.fromRGB(128, 146, 170),
		material = Enum.Material.Slate,
		barHeight = 4.4,
		dress = function(body)
			local attach = body.attach
			local CLOTH = Color3.fromRGB(104, 126, 152)
			local TRIM = Color3.fromRGB(238, 244, 255)
			local SKY = Color3.fromRGB(150, 215, 255)
			attach(body.upperTorso, "Tunic", Vector3.new(2.1, 2.2, 1.3), Vector3.new(0, -0.3, 0), CLOTH, Enum.Material.Fabric)
			attach(body.upperTorso, "Sash", Vector3.new(2.2, 0.24, 1.36), Vector3.new(0, -0.35, 0), TRIM, Enum.Material.Fabric)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.7, 1.6, 1.2), Vector3.new(0, -0.8, 0), CLOTH, Enum.Material.Fabric)
			attach(body.head, "Hood", Vector3.new(1.65, 1.7, 1.65), Vector3.new(0, 0.1, 0.05), CLOTH, Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.26, 0.22, 0.12), Vector3.new(-0.3, 0.08, -0.8), SKY, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.26, 0.22, 0.12), Vector3.new(0.3, 0.08, -0.8), SKY, Enum.Material.Neon)
			attach(body.upperTorso, "Cape", Vector3.new(2.1, 3.0, 0.22), Vector3.new(0, -0.9, 0.72), CLOTH, Enum.Material.Fabric)
			attach(body.upperTorso, "CapeTrim", Vector3.new(2.16, 0.2, 0.28), Vector3.new(0, -2.3, 0.74), TRIM, Enum.Material.Fabric)
			attach(body.handR, "Dagger", Vector3.new(0.16, 2.0, 0.4), Vector3.new(0, -1.0, -0.25), TRIM, Enum.Material.Metal)
			attach(body.handR, "DaggerHilt", Vector3.new(0.7, 0.18, 0.4), Vector3.new(0, -0.05, -0.25), Color3.fromRGB(232, 196, 100), Enum.Material.Metal)
			attach(body.handL, "Dagger2", Vector3.new(0.16, 1.8, 0.4), Vector3.new(0, -0.9, -0.25), TRIM, Enum.Material.Metal)
			attach(body.footL, "WingL", Vector3.new(0.16, 0.9, 0.5), Vector3.new(-0.3, -0.2, 0.4), SKY, Enum.Material.Neon)
			attach(body.footR, "WingR", Vector3.new(0.16, 0.9, 0.5), Vector3.new(0.3, -0.2, 0.4), SKY, Enum.Material.Neon)
		end,
	},
	StormHerald = {
		hp = 110,
		speed = 7,
		damage = 40,
		reward = 16,
		reach = 5.5,
		scale = 1.0,
		skin = Color3.fromRGB(214, 226, 244),
		torsoColor = Color3.fromRGB(238, 244, 255),
		legColor = Color3.fromRGB(170, 186, 208),
		ranged = true,
		boltColor = Color3.fromRGB(150, 215, 255),
		material = Enum.Material.Fabric,
		barHeight = 4.6,
		float = 0.85,
		dress = function(body)
			local attach = body.attach
			local ROBE = Color3.fromRGB(232, 238, 250)
			local GOLD = Color3.fromRGB(232, 196, 100)
			local SKY = Color3.fromRGB(150, 215, 255)
			attach(body.upperTorso, "Robe", Vector3.new(2.2, 2.4, 1.4), Vector3.new(0, -0.4, 0), ROBE, Enum.Material.Fabric)
			attach(body.upperTorso, "RobeTrim", Vector3.new(2.26, 0.24, 1.46), Vector3.new(0, -1.4, 0), GOLD, Enum.Material.Fabric)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.8, 2.0, 1.25), Vector3.new(0, -1.0, 0), ROBE, Enum.Material.Fabric)
			attach(body.head, "Halo", Vector3.new(1.5, 0.16, 1.5), Vector3.new(0, 1.2, 0), SKY, Enum.Material.Neon)
			attach(body.head, "Hood", Vector3.new(1.6, 1.6, 1.6), Vector3.new(0, 0.1, 0.05), ROBE, Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.24, 0.22, 0.12), Vector3.new(-0.28, 0.08, -0.78), SKY, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.24, 0.22, 0.12), Vector3.new(0.28, 0.08, -0.78), SKY, Enum.Material.Neon)
			attach(body.upperTorso, "Sigil", Vector3.new(0.5, 0.5, 0.2), Vector3.new(0, 0.2, -0.72), GOLD, Enum.Material.Metal)
			attach(body.upperTorso, "SigilGem", Vector3.new(0.26, 0.26, 0.14), Vector3.new(0, 0.2, -0.84), SKY, Enum.Material.Neon)
			local haft = attach(body.handR, "Staff", Vector3.new(0.22, 4.6, 0.22), Vector3.new(0, -1.0, -0.2), Color3.fromRGB(198, 186, 168), Enum.Material.Wood)
			attach(haft, "Orb", Vector3.new(0.82, 0.82, 0.82), Vector3.new(0, 2.4, 0), SKY, Enum.Material.Neon)
			attach(haft, "OrbRing", Vector3.new(1.2, 0.14, 1.2), Vector3.new(0, 2.4, 0), GOLD, Enum.Material.Metal)
			attach(body.upperTorso, "WingL", Vector3.new(1.5, 0.2, 1.0), Vector3.new(-1.3, 0.9, 0.3), SKY, Enum.Material.Neon, 0, 0, math.rad(24))
			attach(body.upperTorso, "WingR", Vector3.new(1.5, 0.2, 1.0), Vector3.new(1.3, 0.9, 0.3), SKY, Enum.Material.Neon, 0, 0, math.rad(-24))
			for _, part in ipairs({ body.upperLegL, body.upperLegR, body.lowerLegL, body.lowerLegR, body.footL, body.footR }) do
				part.Transparency = 1
			end
		end,
	},
	ThunderKnight = {
		hp = 380,
		speed = 6.5,
		damage = 80,
		reward = 34,
		reach = 6,
		scale = 1.35,
		skin = Color3.fromRGB(168, 180, 198),
		torsoColor = Color3.fromRGB(198, 208, 224),
		legColor = Color3.fromRGB(120, 134, 156),
		material = Enum.Material.Metal,
		barHeight = 4.8,
		dress = function(body)
			local attach = body.attach
			local STEEL = Color3.fromRGB(202, 212, 228)
			local DARKSTEEL = Color3.fromRGB(120, 134, 156)
			local SKY = Color3.fromRGB(150, 215, 255)
			local GOLD = Color3.fromRGB(232, 196, 100)
			attach(body.upperTorso, "Plate", Vector3.new(2.3, 2.2, 1.2), Vector3.new(0, 0.1, -0.05), STEEL, Enum.Material.Metal)
			attach(body.upperTorso, "PlateBand", Vector3.new(2.36, 0.26, 1.26), Vector3.new(0, -0.5, -0.05), GOLD, Enum.Material.Metal)
			attach(body.upperTorso, "Core", Vector3.new(0.5, 0.5, 0.22), Vector3.new(0, 0.3, -0.68), SKY, Enum.Material.Neon)
			for _, side in ipairs({ -1, 1 }) do
				attach(body.upperTorso, "Pauldron", Vector3.new(1.2, 0.8, 1.2), Vector3.new(1.35 * side, 1.0, 0), STEEL, Enum.Material.Metal, 0, 0, math.rad(-10 * side))
			end
			attach(body.head, "Helm", Vector3.new(1.7, 1.7, 1.7), Vector3.new(0, 0.1, 0.05), STEEL, Enum.Material.Metal)
			attach(body.head, "Visor", Vector3.new(1.2, 0.3, 0.2), Vector3.new(0, 0.06, -0.82), Color3.fromRGB(30, 34, 44), Enum.Material.Metal)
			attach(body.head, "VisorGlow", Vector3.new(0.9, 0.14, 0.12), Vector3.new(0, 0.06, -0.9), SKY, Enum.Material.Neon)
			attach(body.head, "Crest", Vector3.new(0.2, 1.3, 1.0), Vector3.new(0, 1.15, 0.1), Color3.fromRGB(70, 120, 200), Enum.Material.Fabric)
			attach(body.upperArmL, "Shield", Vector3.new(0.36, 3.0, 2.4), Vector3.new(-0.75, 0, -0.2), DARKSTEEL, Enum.Material.Metal)
			attach(body.upperArmL, "ShieldBoss", Vector3.new(0.3, 0.8, 0.8), Vector3.new(-0.95, 0, -0.2), SKY, Enum.Material.Neon)
			local haft = attach(body.handR, "Haft", Vector3.new(0.32, 4.4, 0.32), Vector3.new(0, -1.4, -0.25), Color3.fromRGB(96, 74, 52), Enum.Material.Wood)
			attach(haft, "Head", Vector3.new(1.6, 1.4, 1.6), Vector3.new(0, 2.2, 0), DARKSTEEL, Enum.Material.Metal)
			attach(haft, "HeadCore", Vector3.new(1.7, 0.4, 0.6), Vector3.new(0, 2.2, 0), SKY, Enum.Material.Neon)
		end,
	},
	StormSovereign = {
		hp = 2600,
		speed = 8,
		damage = 120,
		reward = 260,
		reach = 6,
		scale = 2.2,
		skin = Color3.fromRGB(206, 216, 234),
		torsoColor = Color3.fromRGB(232, 238, 252),
		legColor = Color3.fromRGB(150, 164, 190),
		material = Enum.Material.Metal,
		barHeight = 4.8,
		boss = true,
		bossType = "storm",
		displayName = "Storm Sovereign",
		dress = function(body)
			local attach = body.attach
			local STEEL = Color3.fromRGB(224, 232, 248)
			local GOLD = Color3.fromRGB(240, 214, 140)
			local SKY = Color3.fromRGB(150, 215, 255)
			local CAPE = Color3.fromRGB(64, 110, 186)
			attach(body.upperTorso, "Plate", Vector3.new(2.3, 2.2, 1.25), Vector3.new(0, 0.1, -0.05), STEEL, Enum.Material.Metal)
			attach(body.upperTorso, "PlateTrim", Vector3.new(2.36, 0.28, 1.3), Vector3.new(0, -0.55, -0.05), GOLD, Enum.Material.Metal)
			attach(body.upperTorso, "StormCore", Vector3.new(0.7, 0.7, 0.26), Vector3.new(0, 0.35, -0.7), SKY, Enum.Material.Neon)
			attach(body.upperTorso, "CoreHalo", Vector3.new(1.1, 1.1, 0.16), Vector3.new(0, 0.35, -0.64), Color3.fromRGB(90, 140, 210), Enum.Material.Neon)
			for _, side in ipairs({ -1, 1 }) do
				local pad = attach(body.upperTorso, "Pauldron", Vector3.new(1.5, 1.0, 1.5), Vector3.new(1.4 * side, 1.05, 0), STEEL, Enum.Material.Metal, 0, 0, math.rad(-12 * side))
				attach(pad, "Spike", Vector3.new(0.3, 1.1, 0.3), Vector3.new(0.2 * side, 0.75, 0), GOLD, Enum.Material.Metal, 0, 0, math.rad(16 * side))
			end
			attach(body.head, "Helm", Vector3.new(1.75, 1.7, 1.75), Vector3.new(0, 0.12, 0.05), STEEL, Enum.Material.Metal)
			attach(body.head, "CrownRing", Vector3.new(1.5, 0.26, 1.5), Vector3.new(0, 0.98, 0.05), GOLD, Enum.Material.Metal)
			for i = 1, 5 do
				local t = (i - 3) / 2
				attach(body.head, "CrownSpike", Vector3.new(0.18, 0.8, 0.18), Vector3.new(t * 0.5, 1.45, 0.05), GOLD, Enum.Material.Metal, math.rad(-6), 0, math.rad(-t * 12))
			end
			attach(body.head, "Visor", Vector3.new(1.25, 0.32, 0.2), Vector3.new(0, 0.08, -0.84), Color3.fromRGB(30, 34, 44), Enum.Material.Metal)
			attach(body.head, "VisorGlow", Vector3.new(0.96, 0.16, 0.12), Vector3.new(0, 0.08, -0.92), SKY, Enum.Material.Neon)
			attach(body.upperTorso, "Cape", Vector3.new(2.5, 4.0, 0.25), Vector3.new(0, -1.1, 0.8), CAPE, Enum.Material.Fabric)
			attach(body.upperTorso, "CapeTrim", Vector3.new(2.56, 0.24, 0.3), Vector3.new(0, -3.0, 0.82), GOLD, Enum.Material.Fabric)
			local haft = attach(body.handR, "SpearHaft", Vector3.new(0.34, 6.6, 0.34), Vector3.new(0, -1.2, -0.3), Color3.fromRGB(214, 202, 182), Enum.Material.Wood)
			local head = attach(haft, "SpearHead", Vector3.new(0.3, 2.0, 0.9), Vector3.new(0, 3.9, 0), STEEL, Enum.Material.Metal)
			attach(head, "SpearEdge", Vector3.new(0.34, 1.8, 0.3), Vector3.new(0, 0, -0.42), SKY, Enum.Material.Neon)
			attach(haft, "SpearGuard", Vector3.new(1.3, 0.24, 0.4), Vector3.new(0, 2.9, 0), GOLD, Enum.Material.Metal)
			attach(haft, "SpearSpike", Vector3.new(0.26, 0.9, 0.26), Vector3.new(0, -4.0, 0), GOLD, Enum.Material.Metal)
		end,
	},
	DrownedThrall = {
		hp = 170,
		speed = 12,
		damage = 40,
		reward = 16,
		reach = 5,
		scale = 1.05,
		skin = Color3.fromRGB(120, 164, 158),
		torsoColor = Color3.fromRGB(104, 148, 142),
		legColor = Color3.fromRGB(78, 118, 116),
		material = Enum.Material.Slate,
		barHeight = 4.4,
		dress = function(body)
			local attach = body.attach
			local CLOTH = Color3.fromRGB(58, 86, 92)
			local WEED = Color3.fromRGB(76, 130, 96)
			local GLOW = Color3.fromRGB(120, 235, 215)
			attach(body.upperTorso, "Rags", Vector3.new(2.1, 2.2, 1.3), Vector3.new(0, -0.3, 0), CLOTH, Enum.Material.Fabric)
			attach(body.lowerTorso, "Wrap", Vector3.new(1.7, 1.5, 1.2), Vector3.new(0, -0.75, 0), CLOTH, Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.28, 0.24, 0.12), Vector3.new(-0.3, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.28, 0.24, 0.12), Vector3.new(0.3, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "WeedHair", Vector3.new(1.5, 0.8, 1.5), Vector3.new(0, 0.75, 0.1), WEED, Enum.Material.Grass)
			for i = 1, 4 do
				attach(body.head, "Weed", Vector3.new(0.16, 0.7 + i * 0.2, 0.16), Vector3.new(-0.5 + i * 0.32, 0.5, -0.5), WEED, Enum.Material.Grass, math.rad(12), 0, 0)
			end
			attach(body.upperTorso, "Barnacle", Vector3.new(0.3, 0.3, 0.3), Vector3.new(-0.7, 0.4, -0.6), Color3.fromRGB(222, 226, 214), Enum.Material.Slate)
			attach(body.upperTorso, "Barnacle2", Vector3.new(0.24, 0.24, 0.24), Vector3.new(0.6, -0.1, -0.62), Color3.fromRGB(210, 214, 202), Enum.Material.Slate)
			attach(body.handR, "Hook", Vector3.new(0.22, 1.4, 0.22), Vector3.new(0, -0.9, -0.2), Color3.fromRGB(150, 154, 160), Enum.Material.Metal)
		end,
	},
	TidePriest = {
		hp = 150,
		speed = 7,
		damage = 45,
		reward = 18,
		reach = 5.5,
		scale = 1.0,
		skin = Color3.fromRGB(132, 176, 170),
		torsoColor = Color3.fromRGB(150, 190, 184),
		legColor = Color3.fromRGB(96, 132, 130),
		ranged = true,
		boltColor = Color3.fromRGB(120, 235, 215),
		material = Enum.Material.Fabric,
		barHeight = 4.6,
		float = 0.6,
		dress = function(body)
			local attach = body.attach
			local ROBE = Color3.fromRGB(44, 82, 90)
			local CORAL = Color3.fromRGB(210, 150, 140)
			local GLOW = Color3.fromRGB(120, 235, 215)
			attach(body.upperTorso, "Robe", Vector3.new(2.2, 2.4, 1.4), Vector3.new(0, -0.4, 0), ROBE, Enum.Material.Fabric)
			attach(body.upperTorso, "Stole", Vector3.new(0.3, 2.0, 0.16), Vector3.new(-0.4, 0.1, -0.68), GLOW, Enum.Material.Fabric)
			attach(body.upperTorso, "Stole2", Vector3.new(0.3, 2.0, 0.16), Vector3.new(0.4, 0.1, -0.68), GLOW, Enum.Material.Fabric)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.8, 2.0, 1.3), Vector3.new(0, -1.0, 0), ROBE, Enum.Material.Fabric)
			attach(body.head, "Hood", Vector3.new(1.65, 1.7, 1.65), Vector3.new(0, 0.1, 0.05), ROBE, Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.24, 0.22, 0.12), Vector3.new(-0.28, 0.08, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.24, 0.22, 0.12), Vector3.new(0.28, 0.08, -0.8), GLOW, Enum.Material.Neon)
			for i = 1, 5 do
				local t = (i - 3) / 2
				attach(body.head, "Coral", Vector3.new(0.2, 0.8, 0.2), Vector3.new(t * 0.5, 1.1, 0.05), CORAL, Enum.Material.Slate, math.rad(-8), 0, math.rad(-t * 16))
			end
			local haft = attach(body.handR, "Staff", Vector3.new(0.2, 4.4, 0.2), Vector3.new(0, -1.0, -0.2), Color3.fromRGB(54, 74, 78), Enum.Material.Wood)
			attach(haft, "Orb", Vector3.new(0.8, 0.8, 0.8), Vector3.new(0, 2.3, 0), GLOW, Enum.Material.Neon)
			attach(haft, "CoralRing", Vector3.new(1.3, 0.18, 1.3), Vector3.new(0, 2.3, 0), CORAL, Enum.Material.Slate)
		end,
	},
	DrownedAbbot = {
		hp = 3200,
		speed = 8,
		damage = 130,
		reward = 300,
		reach = 6,
		scale = 2.2,
		skin = Color3.fromRGB(120, 164, 158),
		torsoColor = Color3.fromRGB(150, 190, 184),
		legColor = Color3.fromRGB(78, 118, 116),
		material = Enum.Material.Slate,
		barHeight = 4.8,
		boss = true,
		bossType = "drowned",
		displayName = "Drowned Abbot",
		dress = function(body)
			local attach = body.attach
			local ROBE = Color3.fromRGB(40, 76, 84)
			local CORAL = Color3.fromRGB(214, 156, 146)
			local GLOW = Color3.fromRGB(120, 235, 215)
			attach(body.upperTorso, "Robe", Vector3.new(2.35, 2.4, 1.4), Vector3.new(0, -0.4, 0), ROBE, Enum.Material.Fabric)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.95, 2.4, 1.35), Vector3.new(0, -1.2, 0), ROBE, Enum.Material.Fabric)
			attach(body.upperTorso, "Pectoral", Vector3.new(0.7, 0.7, 0.24), Vector3.new(0, 0.4, -0.72), CORAL, Enum.Material.Slate)
			attach(body.upperTorso, "PectoralGem", Vector3.new(0.3, 0.3, 0.14), Vector3.new(0, 0.4, -0.86), GLOW, Enum.Material.Neon)
			attach(body.head, "Mitre", Vector3.new(1.4, 1.8, 1.4), Vector3.new(0, 1.5, 0.05), ROBE, Enum.Material.Fabric)
			for i = 1, 6 do
				local t = (i - 3.5) / 2
				attach(body.head, "MitreCoral", Vector3.new(0.2, 0.9, 0.2), Vector3.new(t * 0.45, 2.4, 0.05), CORAL, Enum.Material.Slate, math.rad(-6), 0, math.rad(-t * 14))
			end
			attach(body.head, "EyeL", Vector3.new(0.34, 0.3, 0.14), Vector3.new(-0.32, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.34, 0.3, 0.14), Vector3.new(0.32, 0.1, -0.8), GLOW, Enum.Material.Neon)
			for i = 1, 4 do
				attach(body.head, "Tentacle", Vector3.new(0.2, 1.4 - i * 0.15, 0.2), Vector3.new(-0.4 + i * 0.26, -1.2, -0.5), CORAL, Enum.Material.Slate, math.rad(8), 0, math.rad(-6 + i * 4))
			end
			attach(body.upperTorso, "Cape", Vector3.new(2.4, 3.6, 0.24), Vector3.new(0, -0.9, 0.78), ROBE, Enum.Material.Fabric)
			local haft = attach(body.handR, "Crozier", Vector3.new(0.26, 6.0, 0.26), Vector3.new(0, -1.4, -0.2), Color3.fromRGB(46, 66, 70), Enum.Material.Wood)
			attach(haft, "CrozierHead", Vector3.new(0.9, 1.4, 0.9), Vector3.new(0, 3.0, 0), CORAL, Enum.Material.Slate)
			attach(haft, "CrozierGem", Vector3.new(0.44, 0.44, 0.3), Vector3.new(0, 3.0, -0.5), GLOW, Enum.Material.Neon)
		end,
	},
	VampireSpawn = {
		hp = 200,
		speed = 15,
		damage = 45,
		reward = 18,
		reach = 5,
		scale = 1.0,
		skin = Color3.fromRGB(222, 210, 214),
		torsoColor = Color3.fromRGB(60, 40, 52),
		legColor = Color3.fromRGB(40, 28, 38),
		material = Enum.Material.Fabric,
		barHeight = 4.4,
		dress = function(body)
			local attach = body.attach
			local COAT = Color3.fromRGB(48, 28, 42)
			local RED = Color3.fromRGB(220, 50, 60)
			attach(body.upperTorso, "Coat", Vector3.new(2.1, 2.3, 1.3), Vector3.new(0, -0.3, 0), COAT, Enum.Material.Fabric)
			attach(body.upperTorso, "Cravat", Vector3.new(0.6, 0.3, 0.2), Vector3.new(0, 0.85, -0.66), RED, Enum.Material.Fabric)
			attach(body.lowerTorso, "CoatTail", Vector3.new(1.8, 1.8, 1.2), Vector3.new(0, -0.9, 0.05), COAT, Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.26, 0.22, 0.12), Vector3.new(-0.28, 0.1, -0.8), RED, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.26, 0.22, 0.12), Vector3.new(0.28, 0.1, -0.8), RED, Enum.Material.Neon)
			attach(body.head, "Hair", Vector3.new(1.5, 0.5, 1.5), Vector3.new(0, 0.8, 0.1), Color3.fromRGB(26, 20, 26), Enum.Material.Fabric)
			attach(body.head, "FangL", Vector3.new(0.1, 0.22, 0.1), Vector3.new(-0.2, -0.55, -0.8), Color3.fromRGB(250, 246, 240))
			attach(body.head, "FangR", Vector3.new(0.1, 0.22, 0.1), Vector3.new(0.2, -0.55, -0.8), Color3.fromRGB(250, 246, 240))
			attach(body.upperTorso, "Cloak", Vector3.new(2.2, 3.0, 0.22), Vector3.new(0, -0.9, 0.72), Color3.fromRGB(30, 18, 26), Enum.Material.Fabric)
			attach(body.handR, "Claw", Vector3.new(0.2, 1.0, 0.2), Vector3.new(0, -0.8, -0.2), RED, Enum.Material.Neon)
		end,
	},
	BloodKnight = {
		hp = 500,
		speed = 7,
		damage = 95,
		reward = 38,
		reach = 6,
		scale = 1.4,
		skin = Color3.fromRGB(150, 60, 66),
		torsoColor = Color3.fromRGB(120, 40, 46),
		legColor = Color3.fromRGB(70, 24, 30),
		material = Enum.Material.Metal,
		barHeight = 4.8,
		dress = function(body)
			local attach = body.attach
			local PLATE = Color3.fromRGB(150, 52, 58)
			local STEEL = Color3.fromRGB(70, 40, 46)
			local GOLD = Color3.fromRGB(238, 200, 120)
			local RED = Color3.fromRGB(255, 70, 70)
			attach(body.upperTorso, "Plate", Vector3.new(2.3, 2.2, 1.25), Vector3.new(0, 0.1, -0.05), PLATE, Enum.Material.Metal)
			attach(body.upperTorso, "PlateTrim", Vector3.new(2.36, 0.26, 1.3), Vector3.new(0, -0.55, -0.05), GOLD, Enum.Material.Metal)
			for _, side in ipairs({ -1, 1 }) do
				local pad = attach(body.upperTorso, "Pauldron", Vector3.new(1.3, 0.9, 1.3), Vector3.new(1.35 * side, 1.0, 0), STEEL, Enum.Material.Metal, 0, 0, math.rad(-10 * side))
				attach(pad, "Spike", Vector3.new(0.24, 0.9, 0.24), Vector3.new(0, 0.7, 0), GOLD, Enum.Material.Metal)
			end
			attach(body.head, "Helm", Vector3.new(1.7, 1.7, 1.7), Vector3.new(0, 0.1, 0.05), STEEL, Enum.Material.Metal)
			attach(body.head, "HornL", Vector3.new(0.2, 0.9, 0.2), Vector3.new(-0.6, 0.95, 0), GOLD, Enum.Material.Metal, 0, 0, math.rad(24))
			attach(body.head, "HornR", Vector3.new(0.2, 0.9, 0.2), Vector3.new(0.6, 0.95, 0), GOLD, Enum.Material.Metal, 0, 0, math.rad(-24))
			attach(body.head, "Visor", Vector3.new(1.1, 0.28, 0.2), Vector3.new(0, 0.06, -0.82), Color3.fromRGB(24, 12, 16), Enum.Material.Metal)
			attach(body.head, "VisorGlow", Vector3.new(0.8, 0.14, 0.12), Vector3.new(0, 0.06, -0.9), RED, Enum.Material.Neon)
			attach(body.upperTorso, "Cape", Vector3.new(2.4, 3.4, 0.22), Vector3.new(0, -0.9, 0.75), Color3.fromRGB(70, 16, 24), Enum.Material.Fabric)
			local haft = attach(body.handR, "Hilt", Vector3.new(0.22, 1.0, 0.22), Vector3.new(0, -0.7, -0.25), STEEL, Enum.Material.Metal)
			local blade = attach(haft, "Blade", Vector3.new(0.24, 3.6, 0.8), Vector3.new(0, 2.4, 0), Color3.fromRGB(196, 196, 208), Enum.Material.Metal)
			attach(blade, "Edge", Vector3.new(0.28, 3.4, 0.2), Vector3.new(0, 0, -0.4), RED, Enum.Material.Neon)
			attach(haft, "Guard", Vector3.new(1.2, 0.22, 0.4), Vector3.new(0, 0.5, 0), GOLD, Enum.Material.Metal)
		end,
	},
	BloodCount = {
		hp = 3400,
		speed = 9,
		damage = 140,
		reward = 320,
		reach = 6,
		scale = 2.2,
		skin = Color3.fromRGB(226, 214, 218),
		torsoColor = Color3.fromRGB(40, 24, 34),
		legColor = Color3.fromRGB(30, 20, 26),
		material = Enum.Material.Fabric,
		barHeight = 4.8,
		boss = true,
		bossType = "vampire",
		displayName = "Blood Count",
		dress = function(body)
			local attach = body.attach
			local COAT = Color3.fromRGB(38, 22, 30)
			local RED = Color3.fromRGB(220, 46, 58)
			local GOLD = Color3.fromRGB(238, 200, 120)
			attach(body.upperTorso, "Coat", Vector3.new(2.3, 2.4, 1.35), Vector3.new(0, -0.35, 0), COAT, Enum.Material.Fabric)
			attach(body.upperTorso, "CoatTrim", Vector3.new(2.36, 0.24, 1.4), Vector3.new(0, -0.6, 0), GOLD, Enum.Material.Fabric)
			attach(body.upperTorso, "Cravat", Vector3.new(0.9, 0.4, 0.24), Vector3.new(0, 0.85, -0.7), RED, Enum.Material.Fabric)
			attach(body.lowerTorso, "Skirt", Vector3.new(2.0, 2.2, 1.35), Vector3.new(0, -1.1, 0), COAT, Enum.Material.Fabric)
			attach(body.head, "Collar", Vector3.new(2.0, 1.0, 0.4), Vector3.new(0, 0.6, 0.5), COAT, Enum.Material.Fabric)
			attach(body.head, "Hair", Vector3.new(1.6, 0.6, 1.6), Vector3.new(0, 0.8, 0.08), Color3.fromRGB(22, 16, 22), Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.26, 0.14), Vector3.new(-0.3, 0.1, -0.82), RED, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.26, 0.14), Vector3.new(0.3, 0.1, -0.82), RED, Enum.Material.Neon)
			for i = 1, 5 do
				local t = (i - 3) / 2
				attach(body.head, "CrownSpike", Vector3.new(0.18, 0.8, 0.18), Vector3.new(t * 0.5, 1.3, 0.05), GOLD, Enum.Material.Metal, math.rad(-6), 0, math.rad(-t * 14))
			end
			attach(body.upperTorso, "Cape", Vector3.new(2.6, 4.2, 0.24), Vector3.new(0, -1.1, 0.82), Color3.fromRGB(80, 18, 28), Enum.Material.Fabric)
			local hilt = attach(body.handR, "RapierHilt", Vector3.new(0.2, 0.9, 0.2), Vector3.new(0, -0.7, -0.25), GOLD, Enum.Material.Metal)
			attach(hilt, "RapierBlade", Vector3.new(0.14, 5.0, 0.2), Vector3.new(0, 2.8, 0), Color3.fromRGB(220, 220, 232), Enum.Material.Metal)
			attach(hilt, "RapierGuard", Vector3.new(0.9, 0.18, 0.3), Vector3.new(0, 0.5, 0), GOLD, Enum.Material.Metal)
		end,
	},
	AshRaider = {
		hp = 230,
		speed = 12,
		damage = 50,
		reward = 20,
		reach = 5,
		scale = 1.05,
		skin = Color3.fromRGB(150, 128, 108),
		torsoColor = Color3.fromRGB(96, 78, 64),
		legColor = Color3.fromRGB(70, 56, 46),
		material = Enum.Material.Fabric,
		barHeight = 4.4,
		element = "fire",
		dress = function(body)
			local attach = body.attach
			local LEATHER = Color3.fromRGB(88, 66, 50)
			local WRAP = Color3.fromRGB(180, 160, 132)
			local GLOW = Color3.fromRGB(255, 170, 90)
			attach(body.upperTorso, "Vest", Vector3.new(2.1, 2.2, 1.3), Vector3.new(0, -0.3, 0), LEATHER, Enum.Material.Fabric)
			attach(body.upperTorso, "Sash", Vector3.new(2.2, 0.26, 1.36), Vector3.new(0, -0.4, 0), WRAP, Enum.Material.Fabric)
			attach(body.lowerTorso, "Wrap", Vector3.new(1.7, 1.5, 1.2), Vector3.new(0, -0.8, 0), LEATHER, Enum.Material.Fabric)
			attach(body.head, "Scarf", Vector3.new(1.75, 0.6, 1.72), Vector3.new(0, -0.35, 0), WRAP, Enum.Material.Fabric)
			attach(body.head, "Goggles", Vector3.new(1.4, 0.3, 0.24), Vector3.new(0, 0.2, -0.8), Color3.fromRGB(40, 34, 30), Enum.Material.Slate)
			attach(body.head, "GoggleGlowL", Vector3.new(0.34, 0.2, 0.12), Vector3.new(-0.32, 0.2, -0.9), GLOW, Enum.Material.Neon)
			attach(body.head, "GoggleGlowR", Vector3.new(0.34, 0.2, 0.12), Vector3.new(0.32, 0.2, -0.9), GLOW, Enum.Material.Neon)
			attach(body.upperTorso, "Hood", Vector3.new(1.8, 1.4, 1.4), Vector3.new(0, 0.85, 0.2), LEATHER, Enum.Material.Fabric)
			attach(body.handR, "Scimitar", Vector3.new(0.2, 2.8, 0.6), Vector3.new(0, -1.3, -0.3), Color3.fromRGB(208, 198, 180), Enum.Material.Metal, 0, 0, math.rad(-8))
			attach(body.handR, "ScimitarHilt", Vector3.new(0.7, 0.18, 0.36), Vector3.new(0, 0.1, -0.3), Color3.fromRGB(96, 70, 44), Enum.Material.Wood)
		end,
	},
	SandWitch = {
		hp = 190,
		speed = 7.5,
		damage = 55,
		reward = 22,
		reach = 5.5,
		scale = 1.0,
		skin = Color3.fromRGB(168, 146, 118),
		torsoColor = Color3.fromRGB(120, 100, 78),
		legColor = Color3.fromRGB(88, 72, 56),
		ranged = true,
		boltColor = Color3.fromRGB(255, 200, 120),
		material = Enum.Material.Fabric,
		barHeight = 4.6,
		element = "fire",
		dress = function(body)
			local attach = body.attach
			local WRAP = Color3.fromRGB(196, 174, 142)
			local DUST = Color3.fromRGB(150, 124, 92)
			local GLOW = Color3.fromRGB(255, 200, 120)
			attach(body.upperTorso, "Wraps", Vector3.new(2.15, 2.3, 1.35), Vector3.new(0, -0.3, 0), WRAP, Enum.Material.Fabric)
			attach(body.upperTorso, "WrapBand", Vector3.new(2.22, 0.26, 1.42), Vector3.new(0, -0.7, 0), DUST, Enum.Material.Fabric)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.75, 2.0, 1.25), Vector3.new(0, -1.0, 0), WRAP, Enum.Material.Fabric)
			attach(body.head, "Veil", Vector3.new(1.7, 1.2, 1.7), Vector3.new(0, -0.15, 0.05), WRAP, Enum.Material.Fabric)
			attach(body.head, "EyeL", Vector3.new(0.24, 0.2, 0.12), Vector3.new(-0.28, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.24, 0.2, 0.12), Vector3.new(0.28, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "Crown", Vector3.new(1.4, 0.3, 1.4), Vector3.new(0, 0.8, 0.05), DUST, Enum.Material.Sandstone)
			attach(body.head, "CrownGem", Vector3.new(0.3, 0.3, 0.14), Vector3.new(0, 0.8, -0.74), GLOW, Enum.Material.Neon)
			local haft = attach(body.handR, "Staff", Vector3.new(0.2, 4.6, 0.2), Vector3.new(0, -1.1, -0.2), Color3.fromRGB(110, 88, 62), Enum.Material.Wood)
			attach(haft, "Orb", Vector3.new(0.76, 0.76, 0.76), Vector3.new(0, 2.4, 0), GLOW, Enum.Material.Neon)
			attach(haft, "OrbSand", Vector3.new(1.0, 0.2, 1.0), Vector3.new(0, 2.4, 0), DUST, Enum.Material.Sandstone)
		end,
	},
	AshenColossus = {
		hp = 3600,
		speed = 7,
		damage = 150,
		reward = 340,
		reach = 6.5,
		scale = 2.4,
		skin = Color3.fromRGB(112, 92, 76),
		torsoColor = Color3.fromRGB(96, 78, 64),
		legColor = Color3.fromRGB(70, 56, 46),
		material = Enum.Material.Sandstone,
		barHeight = 4.8,
		element = "fire",
		boss = true,
		bossType = "ash",
		displayName = "Ashen Colossus",
		dress = function(body)
			local attach = body.attach
			local ROCK = Color3.fromRGB(104, 86, 70)
			local GLOW = Color3.fromRGB(255, 150, 60)
			attach(body.upperTorso, "Slab", Vector3.new(2.4, 2.3, 1.35), Vector3.new(0, 0.05, 0), ROCK, Enum.Material.Sandstone)
			for i = 1, 5 do
				attach(body.upperTorso, "Crack", Vector3.new(0.16, 0.9, 0.12), Vector3.new(-0.8 + i * 0.4, 0.2, -0.7), GLOW, Enum.Material.Neon, 0, 0, math.rad(-10 + i * 5))
			end
			for _, side in ipairs({ -1, 1 }) do
				local pad = attach(body.upperTorso, "Boulder", Vector3.new(1.5, 1.2, 1.5), Vector3.new(1.4 * side, 1.0, 0), ROCK, Enum.Material.Sandstone, 0, 0, math.rad(-8 * side))
				attach(pad, "CrackGlow", Vector3.new(0.3, 0.3, 1.2), Vector3.new(0, 0.5, 0), GLOW, Enum.Material.Neon)
			end
			attach(body.head, "Head", Vector3.new(1.8, 1.6, 1.7), Vector3.new(0, 0.15, 0.05), ROCK, Enum.Material.Sandstone)
			attach(body.head, "Maw", Vector3.new(1.2, 0.36, 0.2), Vector3.new(0, -0.3, -0.82), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.24, 0.14), Vector3.new(-0.34, 0.2, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.24, 0.14), Vector3.new(0.34, 0.2, -0.8), GLOW, Enum.Material.Neon)
			for i = 1, 4 do
				attach(body.upperTorso, "Spine", Vector3.new(0.5, 0.7, 0.5), Vector3.new(0, 1.1 - i * 0.3, 0.72), ROCK, Enum.Material.Sandstone)
			end
			attach(body.handL, "Fist", Vector3.new(1.5, 1.4, 1.5), Vector3.new(0, -0.6, -0.1), ROCK, Enum.Material.Sandstone)
			attach(body.handR, "Fist", Vector3.new(1.5, 1.4, 1.5), Vector3.new(0, -0.6, -0.1), ROCK, Enum.Material.Sandstone)
		end,
	},
	Thornling = {
		hp = 210,
		speed = 14,
		damage = 46,
		reward = 20,
		reach = 5,
		scale = 0.95,
		skin = Color3.fromRGB(118, 96, 62),
		torsoColor = Color3.fromRGB(104, 86, 54),
		legColor = Color3.fromRGB(78, 64, 40),
		material = Enum.Material.Wood,
		barHeight = 4.2,
		dress = function(body)
			local attach = body.attach
			local BARK = Color3.fromRGB(96, 74, 46)
			local LEAF = Color3.fromRGB(110, 190, 96)
			local GLOW = Color3.fromRGB(180, 255, 150)
			attach(body.upperTorso, "Bark", Vector3.new(2.2, 2.3, 1.35), Vector3.new(0, -0.3, 0), BARK, Enum.Material.Wood)
			attach(body.lowerTorso, "Roots", Vector3.new(1.8, 1.6, 1.25), Vector3.new(0, -0.8, 0), BARK, Enum.Material.Wood)
			for i = 1, 5 do
				attach(body.upperTorso, "Thorn", Vector3.new(0.2, 0.7, 0.2), Vector3.new(-0.8 + i * 0.4, 0.5, -0.6), BARK, Enum.Material.Wood, math.rad(-24), 0, 0)
			end
			attach(body.head, "LeafMane", Vector3.new(1.8, 0.8, 1.8), Vector3.new(0, 0.75, 0.1), LEAF, Enum.Material.Grass)
			attach(body.head, "EyeL", Vector3.new(0.28, 0.22, 0.12), Vector3.new(-0.3, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.28, 0.22, 0.12), Vector3.new(0.3, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.handR, "ThornBlade", Vector3.new(0.2, 2.2, 0.5), Vector3.new(0, -1.1, -0.3), LEAF, Enum.Material.Grass)
			attach(body.handL, "ThornBladeL", Vector3.new(0.2, 1.9, 0.5), Vector3.new(0, -1.0, -0.3), LEAF, Enum.Material.Grass)
			attach(body.upperTorso, "Vine", Vector3.new(0.2, 2.4, 0.2), Vector3.new(-1.0, -0.2, -0.4), LEAF, Enum.Material.Grass, 0, 0, math.rad(18))
		end,
	},
	RootColossus = {
		hp = 560,
		speed = 6,
		damage = 100,
		reward = 42,
		reach = 6,
		scale = 1.45,
		skin = Color3.fromRGB(104, 84, 56),
		torsoColor = Color3.fromRGB(88, 70, 46),
		legColor = Color3.fromRGB(64, 52, 34),
		material = Enum.Material.Wood,
		barHeight = 4.8,
		dress = function(body)
			local attach = body.attach
			local BARK = Color3.fromRGB(88, 68, 44)
			local MOSS = Color3.fromRGB(96, 150, 76)
			local GLOW = Color3.fromRGB(180, 255, 150)
			attach(body.upperTorso, "Trunk", Vector3.new(2.4, 2.4, 1.4), Vector3.new(0, 0, 0), BARK, Enum.Material.Wood)
			attach(body.upperTorso, "MossPlate", Vector3.new(2.5, 0.4, 1.5), Vector3.new(0, 0.9, 0), MOSS, Enum.Material.Grass)
			attach(body.lowerTorso, "RootSkirt", Vector3.new(2.0, 1.6, 1.4), Vector3.new(0, -0.9, 0), BARK, Enum.Material.Wood)
			for i = 1, 5 do
				attach(body.lowerTorso, "Root", Vector3.new(0.26, 1.4, 0.26), Vector3.new(-0.8 + i * 0.4, -1.9, 0.2), BARK, Enum.Material.Wood, math.rad(6), 0, math.rad(-14 + i * 7))
			end
			attach(body.head, "BarkHead", Vector3.new(1.8, 1.6, 1.7), Vector3.new(0, 0.15, 0.05), BARK, Enum.Material.Wood)
			attach(body.head, "Canopy", Vector3.new(2.4, 0.9, 2.4), Vector3.new(0, 1.2, 0.05), MOSS, Enum.Material.Grass)
			attach(body.head, "EyeL", Vector3.new(0.32, 0.26, 0.14), Vector3.new(-0.34, 0.15, -0.82), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.32, 0.26, 0.14), Vector3.new(0.34, 0.15, -0.82), GLOW, Enum.Material.Neon)
			attach(body.upperArmL, "BranchL", Vector3.new(1.0, 2.2, 1.0), Vector3.new(0, -0.6, 0), BARK, Enum.Material.Wood)
			attach(body.upperArmR, "BranchR", Vector3.new(1.0, 2.2, 1.0), Vector3.new(0, -0.6, 0), BARK, Enum.Material.Wood)
			attach(body.handL, "FistL", Vector3.new(1.3, 1.2, 1.3), Vector3.new(0, -0.5, 0), BARK, Enum.Material.Wood)
			attach(body.handR, "FistR", Vector3.new(1.3, 1.2, 1.3), Vector3.new(0, -0.5, 0), BARK, Enum.Material.Wood)
		end,
	},
	AncientTreant = {
		hp = 3800,
		speed = 6.5,
		damage = 145,
		reward = 360,
		reach = 6.5,
		scale = 2.5,
		skin = Color3.fromRGB(96, 78, 50),
		torsoColor = Color3.fromRGB(82, 66, 42),
		legColor = Color3.fromRGB(58, 46, 30),
		material = Enum.Material.Wood,
		barHeight = 4.8,
		boss = true,
		bossType = "treant",
		displayName = "Ancient Treant",
		dress = function(body)
			local attach = body.attach
			local BARK = Color3.fromRGB(84, 66, 42)
			local MOSS = Color3.fromRGB(92, 152, 74)
			local GLOW = Color3.fromRGB(190, 255, 160)
			attach(body.upperTorso, "Trunk", Vector3.new(2.45, 2.5, 1.45), Vector3.new(0, 0, 0), BARK, Enum.Material.Wood)
			attach(body.lowerTorso, "RootSkirt", Vector3.new(2.1, 2.0, 1.5), Vector3.new(0, -1.0, 0), BARK, Enum.Material.Wood)
			for i = 1, 7 do
				local a = (i / 7) * math.pi * 2
				attach(body.lowerTorso, "Root", Vector3.new(0.3, 1.8, 0.3), Vector3.new(math.cos(a) * 0.9, -2.2, math.sin(a) * 0.8), BARK, Enum.Material.Wood, math.rad(10), 0, math.rad(math.cos(a) * 16))
			end
			attach(body.upperTorso, "MossCape", Vector3.new(2.6, 1.2, 1.6), Vector3.new(0, 0.9, 0), MOSS, Enum.Material.Grass)
			attach(body.head, "Face", Vector3.new(1.9, 1.7, 1.8), Vector3.new(0, 0.15, 0.05), BARK, Enum.Material.Wood)
			attach(body.head, "Canopy", Vector3.new(3.2, 1.4, 3.0), Vector3.new(0, 1.5, 0.05), MOSS, Enum.Material.Grass)
			attach(body.head, "CanopyTop", Vector3.new(2.0, 1.0, 1.9), Vector3.new(0, 2.4, 0.05), Color3.fromRGB(120, 180, 96), Enum.Material.Grass)
			attach(body.head, "EyeL", Vector3.new(0.38, 0.3, 0.16), Vector3.new(-0.36, 0.2, -0.86), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.38, 0.3, 0.16), Vector3.new(0.36, 0.2, -0.86), GLOW, Enum.Material.Neon)
			attach(body.head, "Maw", Vector3.new(1.0, 0.3, 0.2), Vector3.new(0, -0.5, -0.88), Color3.fromRGB(40, 32, 24), Enum.Material.Wood)
			local armL = attach(body.upperArmL, "Branch", Vector3.new(1.3, 1.6, 1.3), Vector3.new(0, -0.2, 0), BARK, Enum.Material.Wood)
			local armR = attach(body.upperArmR, "Branch", Vector3.new(1.3, 1.6, 1.3), Vector3.new(0, -0.2, 0), BARK, Enum.Material.Wood)
			attach(armL, "TwigL", Vector3.new(0.4, 1.2, 0.4), Vector3.new(-0.7, 0.2, 0), BARK, Enum.Material.Wood, 0, 0, math.rad(30))
			attach(armR, "TwigR", Vector3.new(0.4, 1.2, 0.4), Vector3.new(0.7, 0.2, 0), BARK, Enum.Material.Wood, 0, 0, math.rad(-30))
		end,
	},
	BrassSentry = {
		hp = 240,
		speed = 7,
		damage = 60,
		reward = 24,
		reach = 5.5,
		scale = 1.1,
		skin = Color3.fromRGB(186, 152, 92),
		torsoColor = Color3.fromRGB(158, 126, 72),
		legColor = Color3.fromRGB(110, 88, 52),
		ranged = true,
		boltColor = Color3.fromRGB(255, 190, 90),
		material = Enum.Material.Metal,
		barHeight = 4.4,
		dress = function(body)
			local attach = body.attach
			local BRASS = Color3.fromRGB(190, 152, 88)
			local IRON = Color3.fromRGB(96, 92, 86)
			local GLOW = Color3.fromRGB(255, 190, 90)
			attach(body.upperTorso, "Barrel", Vector3.new(2.1, 2.2, 1.3), Vector3.new(0, -0.2, 0), BRASS, Enum.Material.Metal)
			attach(body.upperTorso, "Belt", Vector3.new(2.2, 0.3, 1.4), Vector3.new(0, -0.5, 0), IRON, Enum.Material.Metal)
			for _, side in ipairs({ -1, 1 }) do
				attach(body.upperTorso, "Gear", Vector3.new(0.9, 0.3, 0.9), Vector3.new(1.2 * side, 0.8, 0), IRON, Enum.Material.Metal, math.rad(90), 0, 0)
			end
			attach(body.head, "Dome", Vector3.new(1.5, 1.4, 1.5), Vector3.new(0, 0.15, 0.05), BRASS, Enum.Material.Metal)
			attach(body.head, "Lens", Vector3.new(0.7, 0.7, 0.2), Vector3.new(0, 0.12, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "LensRim", Vector3.new(0.95, 0.95, 0.14), Vector3.new(0, 0.12, -0.72), IRON, Enum.Material.Metal)
			attach(body.head, "Antenna", Vector3.new(0.14, 0.9, 0.14), Vector3.new(0, 1.1, 0.05), IRON, Enum.Material.Metal)
			attach(body.head, "AntennaTip", Vector3.new(0.24, 0.24, 0.24), Vector3.new(0, 1.55, 0.05), GLOW, Enum.Material.Neon)
			attach(body.handR, "Lance", Vector3.new(0.16, 3.2, 0.16), Vector3.new(0, -1.4, -0.25), BRASS, Enum.Material.Metal)
			attach(body.handR, "LanceTip", Vector3.new(0.3, 0.7, 0.3), Vector3.new(0, 0.3, -0.25), GLOW, Enum.Material.Neon)
		end,
	},
	PistonBrute = {
		hp = 620,
		speed = 6.5,
		damage = 110,
		reward = 46,
		reach = 6.2,
		scale = 1.5,
		skin = Color3.fromRGB(150, 140, 122),
		torsoColor = Color3.fromRGB(120, 112, 98),
		legColor = Color3.fromRGB(90, 84, 72),
		material = Enum.Material.Metal,
		barHeight = 4.8,
		dress = function(body)
			local attach = body.attach
			local IRON = Color3.fromRGB(112, 106, 96)
			local BRASS = Color3.fromRGB(190, 152, 88)
			local GLOW = Color3.fromRGB(255, 190, 90)
			attach(body.upperTorso, "Chest", Vector3.new(2.5, 2.4, 1.45), Vector3.new(0, 0, 0), IRON, Enum.Material.Metal)
			attach(body.upperTorso, "ChestBand", Vector3.new(2.6, 0.3, 1.55), Vector3.new(0, -0.6, 0), BRASS, Enum.Material.Metal)
			attach(body.upperTorso, "Furnace", Vector3.new(0.8, 0.8, 0.3), Vector3.new(0, 0.3, -0.78), GLOW, Enum.Material.Neon)
			for _, side in ipairs({ -1, 1 }) do
				attach(body.upperTorso, "Exhaust", Vector3.new(0.5, 1.2, 0.5), Vector3.new(0.8 * side, 1.3, 0.5), IRON, Enum.Material.Metal)
				attach(body.upperArmL, "Piston", Vector3.new(0.4, 1.6, 0.4), Vector3.new(-0.5, -0.2, 0), BRASS, Enum.Material.Metal)
			end
			attach(body.head, "Head", Vector3.new(1.7, 1.5, 1.6), Vector3.new(0, 0.15, 0.05), IRON, Enum.Material.Metal)
			attach(body.head, "Visor", Vector3.new(1.3, 0.3, 0.2), Vector3.new(0, 0.1, -0.82), Color3.fromRGB(24, 22, 20), Enum.Material.Metal)
			attach(body.head, "VisorGlow", Vector3.new(1.0, 0.16, 0.12), Vector3.new(0, 0.1, -0.9), GLOW, Enum.Material.Neon)
			attach(body.handL, "HammerFist", Vector3.new(1.3, 1.2, 1.3), Vector3.new(0, -0.5, -0.1), IRON, Enum.Material.Metal)
			attach(body.handR, "HammerFistR", Vector3.new(1.3, 1.2, 1.3), Vector3.new(0, -0.5, -0.1), IRON, Enum.Material.Metal)
		end,
	},
	IronAutomaton = {
		hp = 4000,
		speed = 7.5,
		damage = 150,
		reward = 380,
		reach = 6.5,
		scale = 2.3,
		skin = Color3.fromRGB(156, 144, 124),
		torsoColor = Color3.fromRGB(126, 116, 100),
		legColor = Color3.fromRGB(96, 88, 76),
		material = Enum.Material.Metal,
		barHeight = 4.8,
		boss = true,
		bossType = "clockwork",
		displayName = "Iron Automaton",
		dress = function(body)
			local attach = body.attach
			local IRON = Color3.fromRGB(116, 108, 96)
			local BRASS = Color3.fromRGB(198, 158, 92)
			local GLOW = Color3.fromRGB(255, 190, 90)
			attach(body.upperTorso, "Hull", Vector3.new(2.55, 2.5, 1.5), Vector3.new(0, 0, 0), IRON, Enum.Material.Metal)
			attach(body.upperTorso, "HullBand", Vector3.new(2.65, 0.35, 1.6), Vector3.new(0, -0.55, 0), BRASS, Enum.Material.Metal)
			attach(body.upperTorso, "Furnace", Vector3.new(1.0, 1.0, 0.4), Vector3.new(0, 0.3, -0.8), GLOW, Enum.Material.Neon)
			for _, side in ipairs({ -1, 1 }) do
				attach(body.upperTorso, "Gear", Vector3.new(1.6, 0.4, 1.6), Vector3.new(1.6 * side, 0.9, 0), BRASS, Enum.Material.Metal, math.rad(90), 0, 0)
				attach(body.upperTorso, "Chimney", Vector3.new(0.5, 1.6, 0.5), Vector3.new(0.9 * side, 1.6, 0.6), IRON, Enum.Material.Metal)
			end
			attach(body.head, "Head", Vector3.new(1.9, 1.7, 1.8), Vector3.new(0, 0.15, 0.05), IRON, Enum.Material.Metal)
			attach(body.head, "Eye", Vector3.new(0.6, 0.6, 0.24), Vector3.new(0, 0.15, -0.86), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeRim", Vector3.new(0.9, 0.9, 0.16), Vector3.new(0, 0.15, -0.78), BRASS, Enum.Material.Metal)
			attach(body.head, "CrownGear", Vector3.new(1.6, 0.4, 1.6), Vector3.new(0, 1.1, 0.05), BRASS, Enum.Material.Metal, math.rad(90), 0, 0)
			local shaft = attach(body.handR, "Shaft", Vector3.new(0.4, 5.4, 0.4), Vector3.new(0, -1.3, -0.3), IRON, Enum.Material.Metal)
			attach(shaft, "MaulHead", Vector3.new(2.2, 2.0, 2.2), Vector3.new(0, 2.8, 0), IRON, Enum.Material.Metal)
			attach(shaft, "MaulCore", Vector3.new(2.3, 0.6, 0.7), Vector3.new(0, 2.8, 0), GLOW, Enum.Material.Neon)
			attach(body.handL, "Fist", Vector3.new(1.6, 1.5, 1.6), Vector3.new(0, -0.5, 0), IRON, Enum.Material.Metal)
		end,
	},
	VoidSpawn = {
		hp = 260,
		speed = 14,
		damage = 55,
		reward = 24,
		reach = 5,
		scale = 1.05,
		skin = Color3.fromRGB(58, 44, 78),
		torsoColor = Color3.fromRGB(44, 32, 62),
		legColor = Color3.fromRGB(32, 24, 46),
		material = Enum.Material.Slate,
		barHeight = 4.4,
		dress = function(body)
			local attach = body.attach
			local VOID = Color3.fromRGB(36, 26, 52)
			local GLOW = Color3.fromRGB(200, 130, 255)
			attach(body.upperTorso, "Shell", Vector3.new(2.2, 2.3, 1.35), Vector3.new(0, -0.25, 0), VOID, Enum.Material.Slate)
			attach(body.upperTorso, "Rift", Vector3.new(0.5, 1.4, 0.24), Vector3.new(0, 0.1, -0.7), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeL", Vector3.new(0.3, 0.24, 0.14), Vector3.new(-0.32, 0.1, -0.8), GLOW, Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.3, 0.24, 0.14), Vector3.new(0.32, 0.1, -0.8), GLOW, Enum.Material.Neon)
			for i = 1, 5 do
				local t = (i - 3) / 2
				attach(body.head, "Horn", Vector3.new(0.16, 0.9, 0.16), Vector3.new(t * 0.45, 1.1, 0), GLOW, Enum.Material.Neon, math.rad(-8), 0, math.rad(-t * 20))
			end
			for i = 1, 3 do
				attach(body.upperTorso, "Tendril", Vector3.new(0.18, 1.6, 0.18), Vector3.new(-0.6 + i * 0.6, -1.4, 0.6), VOID, Enum.Material.Slate, math.rad(10), 0, math.rad(-10 + i * 10))
			end
			attach(body.handR, "Claw", Vector3.new(0.2, 1.2, 0.2), Vector3.new(0, -0.9, -0.2), GLOW, Enum.Material.Neon)
		end,
	},
	RiftEye = {
		hp = 220,
		speed = 8,
		damage = 65,
		reward = 26,
		reach = 5.5,
		scale = 1.1,
		skin = Color3.fromRGB(52, 38, 72),
		torsoColor = Color3.fromRGB(40, 30, 58),
		legColor = Color3.fromRGB(28, 20, 42),
		ranged = true,
		boltColor = Color3.fromRGB(200, 130, 255),
		material = Enum.Material.Slate,
		barHeight = 4.6,
		float = 1.2,
		dress = function(body)
			local attach = body.attach
			local VOID = Color3.fromRGB(34, 24, 50)
			local GLOW = Color3.fromRGB(200, 130, 255)
			attach(body.upperTorso, "Cloak", Vector3.new(2.1, 2.2, 1.3), Vector3.new(0, -0.3, 0), VOID, Enum.Material.Slate)
			attach(body.lowerTorso, "Skirt", Vector3.new(1.7, 1.8, 1.2), Vector3.new(0, -0.9, 0), VOID, Enum.Material.Slate)
			for i = 1, 4 do
				local a = (i / 4) * math.pi * 2
				attach(body.lowerTorso, "Tendril", Vector3.new(0.18, 1.4, 0.18), Vector3.new(math.cos(a) * 0.5, -2.0, math.sin(a) * 0.4), VOID, Enum.Material.Slate, math.rad(math.cos(a) * 14), 0, math.rad(math.sin(a) * 14))
			end
			attach(body.head, "Orb", Vector3.new(1.6, 1.6, 1.6), Vector3.new(0, 0.15, 0.05), VOID, Enum.Material.Slate)
			attach(body.head, "Iris", Vector3.new(0.85, 0.85, 0.3), Vector3.new(0, 0.15, -0.78), GLOW, Enum.Material.Neon)
			attach(body.head, "Pupil", Vector3.new(0.34, 0.34, 0.16), Vector3.new(0, 0.15, -0.92), Color3.fromRGB(20, 12, 30), Enum.Material.Slate)
			for i = 1, 6 do
				local a = (i / 6) * math.pi * 2
				attach(body.head, "Lash", Vector3.new(0.14, 0.7, 0.14), Vector3.new(math.cos(a) * 0.85, 0.15 + math.sin(a) * 0.85, 0.05), VOID, Enum.Material.Slate, 0, 0, math.rad(math.cos(a) * 30))
			end
			for _, part in ipairs({ body.upperLegL, body.upperLegR, body.lowerLegL, body.lowerLegR, body.footL, body.footR }) do
				part.Transparency = 1
			end
		end,
	},
	VoidHerald = {
		hp = 4200,
		speed = 8,
		damage = 160,
		reward = 400,
		reach = 6.5,
		scale = 2.3,
		skin = Color3.fromRGB(48, 34, 68),
		torsoColor = Color3.fromRGB(36, 26, 54),
		legColor = Color3.fromRGB(26, 18, 40),
		material = Enum.Material.Slate,
		barHeight = 4.8,
		boss = true,
		bossType = "void",
		displayName = "Void Herald",
		dress = function(body)
			local attach = body.attach
			local VOID = Color3.fromRGB(30, 22, 46)
			local GLOW = Color3.fromRGB(200, 130, 255)
			attach(body.upperTorso, "Robes", Vector3.new(2.35, 2.5, 1.4), Vector3.new(0, -0.35, 0), VOID, Enum.Material.Slate)
			attach(body.upperTorso, "Rift", Vector3.new(0.8, 1.8, 0.28), Vector3.new(0, 0.2, -0.74), GLOW, Enum.Material.Neon)
			attach(body.lowerTorso, "Skirt", Vector3.new(2.0, 2.6, 1.35), Vector3.new(0, -1.2, 0), VOID, Enum.Material.Slate)
			for i = 1, 7 do
				local a = (i / 7) * math.pi * 2
				attach(body.lowerTorso, "Tendril", Vector3.new(0.2, 1.8, 0.2), Vector3.new(math.cos(a) * 0.7, -2.6, math.sin(a) * 0.6), VOID, Enum.Material.Slate, math.rad(math.cos(a) * 12), 0, math.rad(math.sin(a) * 12))
			end
			attach(body.head, "Hood", Vector3.new(1.9, 1.8, 1.85), Vector3.new(0, 0.1, 0.05), VOID, Enum.Material.Slate)
			attach(body.head, "FaceVoid", Vector3.new(1.4, 1.3, 0.3), Vector3.new(0, 0.06, -0.8), Color3.fromRGB(10, 6, 16), Enum.Material.Slate)
			for i = 1, 3 do
				local t = (i - 2) / 2
				attach(body.head, "Eye", Vector3.new(0.26, 0.22, 0.14), Vector3.new(t * 0.42, 0.12, -0.92), GLOW, Enum.Material.Neon)
			end
			for i = 1, 3 do
				attach(body.head, "EyeLow", Vector3.new(0.2, 0.16, 0.12), Vector3.new(-0.3 + (i - 1) * 0.3, -0.3, -0.9), GLOW, Enum.Material.Neon)
			end
			for i = 1, 7 do
				local t = (i - 4) / 3
				attach(body.head, "Crown", Vector3.new(0.16, 1.2, 0.16), Vector3.new(t * 0.7, 1.3, 0.05), GLOW, Enum.Material.Neon, math.rad(-6), 0, math.rad(-t * 16))
			end
			attach(body.upperTorso, "Cape", Vector3.new(2.6, 4.4, 0.24), Vector3.new(0, -1.1, 0.84), VOID, Enum.Material.Slate)
			local haft = attach(body.handR, "Staff", Vector3.new(0.3, 6.4, 0.3), Vector3.new(0, -1.4, -0.25), VOID, Enum.Material.Slate)
			attach(haft, "Halo", Vector3.new(1.8, 0.2, 1.8), Vector3.new(0, 3.4, 0), GLOW, Enum.Material.Neon)
			attach(haft, "HaloCore", Vector3.new(0.7, 0.7, 0.7), Vector3.new(0, 3.4, 0), VOID, Enum.Material.Slate)
		end,
	},
	Boss = {
		hp = 2600,
		speed = 8,
		damage = 130,
		reward = 200,
		reach = 5,
		scale = 2.3,
		skin = OGRE,
		torsoColor = OGRE,
		legColor = OGRE_DARK,
		material = Enum.Material.Slate,
		barHeight = 4.8,
		boss = true,
		bossType = "ogre",
		displayName = "Castle Ogre",
		dress = function(body)
			local attach = body.attach
			attach(body.upperTorso, "Belly", Vector3.new(2.3, 1.3, 1.2), Vector3.new(0, -0.35, -0.05), OGRE)
			attach(body.upperTorso, "FurL", Vector3.new(1.1, 0.7, 1.2), Vector3.new(-1.3, 1.1, 0), Color3.fromRGB(70, 52, 38), Enum.Material.Fabric)
			attach(body.upperTorso, "FurR", Vector3.new(1.1, 0.7, 1.2), Vector3.new(1.3, 1.1, 0), Color3.fromRGB(70, 52, 38), Enum.Material.Fabric)
			attach(body.lowerTorso, "Loincloth", Vector3.new(2.15, 0.9, 1.2), Vector3.new(0, -0.15, 0), Color3.fromRGB(70, 52, 38), Enum.Material.Fabric)
			attach(body.head, "HornL", Vector3.new(0.35, 1.2, 0.35), Vector3.new(-0.55, 0.95, 0), BONE, nil, 0, 0, math.rad(22))
			attach(body.head, "HornR", Vector3.new(0.35, 1.2, 0.35), Vector3.new(0.55, 0.95, 0), BONE, nil, 0, 0, math.rad(-22))
			attach(body.head, "EyeL", Vector3.new(0.34, 0.3, 0.14), Vector3.new(-0.36, 0.2, -0.78), Color3.fromRGB(255, 60, 50), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.34, 0.3, 0.14), Vector3.new(0.36, 0.2, -0.78), Color3.fromRGB(255, 60, 50), Enum.Material.Neon)
			attach(body.head, "Brow", Vector3.new(1.3, 0.16, 0.14), Vector3.new(0, 0.5, -0.78), OGRE_DARK)
			attach(body.head, "Teeth", Vector3.new(1.1, 0.18, 0.12), Vector3.new(0, -0.42, -0.78), Color3.fromRGB(250, 246, 230))
			local club = attach(body.handR, "Club", Vector3.new(0.9, 3.6, 0.9), Vector3.new(0, -1.2, 0), WOOD, Enum.Material.Wood)
			attach(club, "ClubHead", Vector3.new(2.0, 1.8, 2.0), Vector3.new(0, 2.1, 0), WOOD, Enum.Material.Wood)

			-- ogre: skull pauldrons, back spines, bone-studded club
			for _, side in ipairs({ -1, 1 }) do
				local pad = attach(body.upperTorso, "BonePad", Vector3.new(0.95, 0.5, 1.05), Vector3.new(1.6 * side, 1.0, 0), BONE, nil, 0, 0, math.rad(-10 * side))
				attach(pad, "PadHorn", Vector3.new(0.2, 0.5, 0.2), Vector3.new(0.28 * side, 0.32, 0), BONE, nil, 0, 0, math.rad(24 * side))
			end
			for i = 1, 3 do
				attach(body.upperTorso, "Spine" .. i, Vector3.new(0.34, 0.9 - i * 0.1, 0.34), Vector3.new(0, 0.85 - i * 0.45, 0.66), BONE_DARK)
			end
			attach(body.upperArmL, "BandL", Vector3.new(1.2, 0.34, 1.2), Vector3.new(0, 0.5, 0), Color3.fromRGB(70, 52, 38), Enum.Material.Fabric)
			attach(body.upperArmR, "BandR", Vector3.new(1.2, 0.34, 1.2), Vector3.new(0, 0.5, 0), Color3.fromRGB(70, 52, 38), Enum.Material.Fabric)
			attach(body.lowerTorso, "BeltSkull", Vector3.new(0.6, 0.6, 0.4), Vector3.new(0, -0.1, -0.66), BONE)
			attach(body.head, "Nostril", Vector3.new(0.6, 0.18, 0.16), Vector3.new(0, 0.02, -0.82), OGRE_DARK)
			attach(body.head, "Chin", Vector3.new(0.9, 0.3, 0.4), Vector3.new(0, -0.62, -0.66), OGRE_DARK)
			attach(body.head, "TuskL", Vector3.new(0.2, 0.5, 0.2), Vector3.new(-0.42, -0.62, -0.7), BONE, nil, 0, 0, math.rad(14))
			attach(body.head, "TuskR", Vector3.new(0.2, 0.5, 0.2), Vector3.new(0.42, -0.62, -0.7), BONE, nil, 0, 0, math.rad(-14))
			attach(body.footL, "ClawL", Vector3.new(0.26, 0.24, 0.5), Vector3.new(0, 0.02, -0.72), BONE)
			attach(body.footR, "ClawR", Vector3.new(0.26, 0.24, 0.5), Vector3.new(0, 0.02, -0.72), BONE)
			for i = 1, 4 do
				local a = (i / 4) * math.pi * 2
				local off = Vector3.new(math.cos(a) * 0.85, 1.75, math.sin(a) * 0.85)
				attach(club, "ClubSpike" .. i, Vector3.new(0.34, 0.7, 0.34), off, BONE, nil, math.rad(math.sin(a) * 22), 0, math.rad(-math.cos(a) * 22))
			end
		end,
	},
	BoneLord = {
		hp = 2400,
		speed = 9,
		damage = 90,
		reward = 220,
		reach = 6,
		scale = 2.2,
		skin = BONE,
		torsoColor = BONE,
		legColor = BONE_DARK,
		material = Enum.Material.Slate,
		barHeight = 4.8,
		boss = true,
		bossType = "bone",
		displayName = "Bone Lord",
		dress = function(body)
			local attach = body.attach
			for i = 1, 3 do
				attach(body.upperTorso, "Rib" .. i, Vector3.new(2.0, 0.16, 0.16), Vector3.new(0, 0.55 - (i - 1) * 0.42, -0.55), BONE_DARK)
			end
			attach(body.upperTorso, "Cape", Vector3.new(1.9, 2.6, 0.12), Vector3.new(0, 0.2, 0.62), Color3.fromRGB(58, 40, 80), Enum.Material.Fabric)
			attach(body.upperTorso, "PauldronL", Vector3.new(0.9, 0.4, 1.0), Vector3.new(-1.3, 1.2, 0), BONE_DARK)
			attach(body.upperTorso, "PauldronR", Vector3.new(0.9, 0.4, 1.0), Vector3.new(1.3, 1.2, 0), BONE_DARK)
			attach(body.head, "Crown", Vector3.new(1.72, 0.3, 1.72), Vector3.new(0, 0.8, 0), Color3.fromRGB(232, 190, 90), Enum.Material.Metal)
			for i = 1, 4 do
				local a = (i / 4) * math.pi * 2
				attach(body.head, "Spike" .. i, Vector3.new(0.22, 0.45, 0.22), Vector3.new(math.cos(a) * 0.6, 1.05, math.sin(a) * 0.6), Color3.fromRGB(232, 190, 90), Enum.Material.Metal)
			end
			attach(body.head, "EyeL", Vector3.new(0.34, 0.34, 0.14), Vector3.new(-0.32, 0.18, -0.76), Color3.fromRGB(120, 255, 180), Enum.Material.Neon)
			attach(body.head, "EyeR", Vector3.new(0.34, 0.34, 0.14), Vector3.new(0.32, 0.18, -0.76), Color3.fromRGB(120, 255, 180), Enum.Material.Neon)
			attach(body.head, "Jaw", Vector3.new(0.9, 0.24, 0.55), Vector3.new(0, -0.52, -0.35), BONE_DARK)
			local blade = attach(body.handR, "GreatBlade", Vector3.new(0.5, 5.2, 0.9), Vector3.new(0, -2.2, -0.2), Color3.fromRGB(225, 235, 245), Enum.Material.Metal)
			attach(blade, "BladeGlow", Vector3.new(0.14, 5.0, 0.2), Vector3.new(0, 0, -0.48), Color3.fromRGB(120, 255, 180), Enum.Material.Neon)

			-- the lord: tattered robe, crown gems, shoulder spikes, rune-etched blade
			attach(body.lowerTorso, "Robe", Vector3.new(2.5, 3.2, 1.6), Vector3.new(0, -1.5, 0), Color3.fromRGB(46, 34, 64), Enum.Material.Fabric)
			attach(body.lowerTorso, "RobeHem", Vector3.new(2.6, 0.2, 1.7), Vector3.new(0, -3.05, 0), Color3.fromRGB(88, 62, 120), Enum.Material.Fabric)
			attach(body.upperTorso, "Collar", Vector3.new(2.2, 0.4, 1.3), Vector3.new(0, 0.95, 0), Color3.fromRGB(88, 62, 120), Enum.Material.Fabric)
			attach(body.upperTorso, "CapeTrim", Vector3.new(2.0, 0.18, 0.14), Vector3.new(0, -0.95, 0.62), Color3.fromRGB(120, 90, 170), Enum.Material.Fabric)
			for _, side in ipairs({ -1, 1 }) do
				attach(body.upperTorso, "Spike", Vector3.new(0.18, 0.7, 0.18), Vector3.new(1.3 * side, 1.35, 0.2), BONE, nil, 0, 0, math.rad(-18 * side))
			end
			for i = 1, 3 do
				local a = (i / 3) * math.pi * 2
				local gemOff = Vector3.new(math.cos(a) * 0.62, 0.72, math.sin(a) * 0.62)
				attach(body.head, "Gem" .. i, Vector3.new(0.22, 0.22, 0.16), gemOff, Color3.fromRGB(120, 255, 180), Enum.Material.Neon)
			end
			attach(body.head, "JawFang", Vector3.new(0.16, 0.34, 0.16), Vector3.new(-0.3, -0.5, -0.62), BONE)
			attach(body.head, "JawFangR", Vector3.new(0.16, 0.34, 0.16), Vector3.new(0.3, -0.5, -0.62), BONE)
			attach(body.upperTorso, "ChainL", Vector3.new(0.18, 1.4, 0.18), Vector3.new(-0.55, 0.1, -0.5), Color3.fromRGB(120, 126, 140), Enum.Material.Metal, 0, 0, math.rad(18))
			attach(body.upperTorso, "ChainR", Vector3.new(0.18, 1.4, 0.18), Vector3.new(0.55, 0.1, -0.5), Color3.fromRGB(120, 126, 140), Enum.Material.Metal, 0, 0, math.rad(-18))
			for i = 1, 3 do
				attach(body.handL, "Claw" .. i, Vector3.new(0.16, 0.5, 0.16), Vector3.new((i - 2) * 0.22, -0.4, -0.2), BONE, nil, math.rad(-16 + i * 8), 0, 0)
			end
			attach(blade, "Rune1", Vector3.new(0.16, 0.9, 0.1), Vector3.new(0, 1.5, -0.5), Color3.fromRGB(120, 255, 180), Enum.Material.Neon)
			attach(blade, "Rune2", Vector3.new(0.16, 0.9, 0.1), Vector3.new(0, -0.6, -0.5), Color3.fromRGB(120, 255, 180), Enum.Material.Neon)
			attach(blade, "Guard", Vector3.new(1.4, 0.26, 0.5), Vector3.new(0, 2.15, 0), Color3.fromRGB(120, 255, 180), Enum.Material.Neon)
		end,
	},
}

local function makeHealthBar(part, height, boss)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HealthBar"
	billboard.Size = UDim2.fromOffset(boss and 150 or 54, boss and 14 or 7)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	billboard.AlwaysOnTop = true
	billboard.MaxDistance = 220
	billboard.Adornee = part
	billboard.Parent = part

	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.fromRGB(12, 10, 10)
	back.BackgroundTransparency = 0.15
	back.BorderSizePixel = 0
	back.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = back

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = boss and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(240, 110, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back

	return fill
end

local function flatDistance(a, b)
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function nearestTarget(position)
	local best = nil
	local bestDist = math.huge
	for _, target in ipairs(Enemies.targets) do
		if target.hrp and target.hrp.Parent then
			local dist = flatDistance(target.hrp.Position, position)
			if dist < bestDist then
				bestDist = dist
				best = target
			end
		end
	end
	return best, bestDist
end

local function deathBurst(position, color, size)
	local burst = Instance.new("Part")
	burst.Shape = Enum.PartType.Ball
	burst.Anchored = true
	burst.CanCollide = false
	burst.CanQuery = false
	burst.CanTouch = false
	burst.Material = Enum.Material.Neon
	burst.Color = color
	burst.Transparency = 0.35
	burst.Size = Vector3.new(size, size, size)
	burst.Position = position
	burst.Parent = workspace

	TweenService:Create(burst, TweenInfo.new(0.3), {
		Size = Vector3.new(size * 3, size * 3, size * 3),
		Transparency = 1,
	}):Play()

	task.delay(0.35, function()
		if burst.Parent then
			burst:Destroy()
		end
	end)
end

function Enemies.init(parent)
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Enemies"
	folder.Parent = parent
	list = {}
	arrows = {}
	shockwaves = {}
end

function Enemies.list()
	return list
end

-- A noise the blind Warden can hear. `loudness` multiplies its hearing range:
-- swinging a sword is ~2.4x, a sprint is ~1.9x, a footstep is ~1x.
function Enemies.emitNoise(position, loudness)
	loudness = loudness or 1
	for _, enemy in ipairs(list) do
		if enemy.alive and enemy.blind and enemy.part then
			local range = (enemy.hearing or 70) * loudness
			if flatDistance(enemy.part.Position, position) <= range then
				enemy.heardAt = position
				enemy.hearUntil = os.clock() + 5
			end
		end
	end
end

function Enemies.count()
	local n = 0
	for _, enemy in ipairs(list) do
		if enemy.alive then
			n = n + 1
		end
	end
	return n
end

function Enemies.boss()
	for _, enemy in ipairs(list) do
		if enemy.alive and enemy.isBoss then
			return enemy
		end
	end
	return nil
end

function Enemies.spawn(kind, position, room)
	if not folder then
		return nil
	end
	local def = KINDS[kind] or KINDS.Goblin
	local growth = Config.enemyHPGrowth(room or 1)
	local hp = def.hp * (def.boss and (1 + 0.12 * ((room or 1) - 5)) or growth)
	local scale = def.scale
	-- 3.7 * scale is exactly how far the soles sit below the root, so a root at
	-- that height puts the feet on the floor. It used to add 0.9, which made every
	-- enemy hover a stud above the ground - the "floating" look.
	local groundY = 0
	-- `stand` is how far the soles sit below the root. Humanoids: 3.7. Beasts have
	-- four legs and a different height, so each kind can declare its own.
	local center = Vector3.new(position.X, groundY + (def.stand or 3.7) * scale, position.Z)

	local model = Instance.new("Model")
	model.Name = kind

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1) * scale
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Transparency = 1
	root.CFrame = CFrame.lookAt(center, center + Vector3.new(0, 0, 1))
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = folder

	local body
	if def.beast then
		body = buildBeastBody(model, root, def)
	else
		body = buildBody(model, root, def)
		if def.dress then
			def.dress(body)
		end
	end

	local glowParent = body.upperTorso or body.torso or root

	local tintParts = {}
	for _, piece in ipairs(model:GetChildren()) do
		if piece:IsA("BasePart") and piece ~= root then
			tintParts[#tintParts + 1] = { part = piece, color = piece.Color }
		end
	end

	local glowColor = def.glowColor or (def.boss and Color3.fromRGB(255, 90, 60)) or def.headColor or def.skin
	local light = Instance.new("PointLight")
	light.Color = glowColor
	light.Range = def.glowRange or (def.boss and 55 or 12)
	light.Brightness = def.glowBrightness or (def.boss and 2.2 or 0.35)
	light.Parent = glowParent

	local enemy = {
		kind = kind,
		model = model,
		part = root,
		body = body,
		rig = body.rig,
		fill = makeHealthBar(root, def.barHeight * scale, def.boss),
		hp = hp,
		maxHp = hp,
		speed = def.speed * (Config.ActiveDifficulty and Config.ActiveDifficulty.speed or 1) * ((Config.ActiveRule and Config.ActiveRule.enemySpeed) or 1),
		damage = def.damage * Config.enemyDamageScale(room or 1) * (Config.ActiveDifficulty and Config.ActiveDifficulty.damage or 1) * ((Config.ActiveRule and Config.ActiveRule.enemyDamage) or 1),
		reward = def.reward,
		element = def.element,
		reach = def.reach or 4.5,
		ranged = def.ranged or false,
		rangedBoltColor = def.boltColor,
		isBoss = def.boss or false,
		blind = def.blind or false,
		beast = def.beast or false,
		float = def.float or 0,
		support = def.support or false,
		healRange = def.healRange,
		healCooldown = def.healCooldown,
		healShare = def.healShare,
		nextHeal = 0,
		fireball = def.fireball,
		nextFireball = 0,
		nextSpecial = os.clock() + 6,
		hearing = def.hearing or 70,
		hearUntil = 0,
		hitRadius = 2.0 * scale,
		alive = true,
		isMoving = false,
		animPhase = rng:NextNumber(0, 6),
		attackAnim = 0,
		hitAnim = 0,
		scale = scale,
		yaw = math.pi,
		nextMelee = 0,
		nextShot = os.clock() + 1.5,
		slowUntil = 0,
		slowFactor = 1,
		frozenUntil = 0,
		state = "chase",
		stateTimer = def.boss and 4 or 0,
		chargeDir = Vector3.new(0, 0, 1),
		slamTimer = def.boss and 7 or 0,
		summoned = {},
		baseColor = def.skin,
		baseY = center.Y,
		setTint = function(color)
			for _, entry in ipairs(tintParts) do
				entry.part.Color = color
			end
		end,
		restoreTint = function()
			for _, entry in ipairs(tintParts) do
				entry.part.Color = entry.color
			end
		end,
	}

	list[#list + 1] = enemy
	return enemy
end

local function removeEnemy(enemy)
	enemy.alive = false
	local root = enemy.part
	local model = enemy.model
	if root then
		deathBurst(root.Position, enemy.baseColor, math.max(root.Size.X, root.Size.Y) * 1.4)
	end
	if model and model.Parent then
		model:Destroy()
	elseif root and root.Parent then
		root:Destroy()
	end
end

function Enemies.damage(enemy, amount, killer, crit)
	if not enemy or not enemy.alive then
		return
	end
	if killer and Enemies.applyCombo then
		amount = Enemies.applyCombo(killer, amount)
	end
	if enemy.shockUntil and enemy.shockUntil > os.clock() then
		amount = amount * (Config.Combat and Config.Combat.shock and Config.Combat.shock.damage or 1)
	end
	enemy.hp = enemy.hp - amount
	-- A short flinch: the body leans away from the hit for a fifth of a second.
	enemy.hitAnim = 0.22

	-- knockback: pushed away from whoever hit it, capped so it never teleports
	if killer and killer.Character then
		local attacker = killer.Character:FindFirstChild("HumanoidRootPart")
		local part = enemy.part
		if attacker and part then
			local combat = Config.Combat or {}
			local flat = Vector3.new(part.Position.X - attacker.Position.X, 0, part.Position.Z - attacker.Position.Z)
			if flat.Magnitude > 0.2 then
				local push = math.min(combat.knockbackMax or 6, (combat.knockbackBase or 1.4) + amount * (combat.knockbackPerDamage or 0.015))
				if enemy.isBoss then
					push = push * 0.25
				end
				enemy.knockback = (enemy.knockback or Vector3.new()) + flat.Unit * push
				enemy.knockbackTime = 0.18
			end
		end
	end

	if Enemies.onHit then
		Enemies.onHit(enemy, killer, amount, crit == true)
	end
	if enemy.fill then
		enemy.fill.Size = UDim2.fromScale(math.clamp(enemy.hp / enemy.maxHp, 0, 1), 1)
	end
	if killer and Enemies.registerCombo then
		Enemies.registerCombo(killer)
	end
	if enemy.hp <= 0 then
		if enemy.part then
			enemy.deathPosition = enemy.part.Position
		end
		removeEnemy(enemy)
		if Enemies.onKill then
			Enemies.onKill(enemy, killer)
		end
	end
end

function Enemies.freezeAll(duration)
	local untilTime = os.clock() + duration
	local frozen = 0
	for _, enemy in ipairs(list) do
		if enemy.alive then
			enemy.frozenUntil = math.max(enemy.frozenUntil or 0, untilTime)
			frozen = frozen + 1
		end
	end
	return frozen
end

function Enemies.applySlow(center, radius, factor, duration)
	local untilTime = os.clock() + duration
	for _, enemy in ipairs(list) do
		if enemy.alive and not enemy.isBoss then
			if flatDistance(enemy.part.Position, center) <= radius + enemy.hitRadius then
				enemy.slowFactor = math.min(enemy.slowFactor or 1, factor)
				enemy.slowUntil = math.max(enemy.slowUntil or 0, untilTime)
			end
		end
	end
end

function Enemies.damageInRadius(origin, radius, amount, killer)	for _, enemy in ipairs(list) do
		if enemy.alive then
			if flatDistance(enemy.part.Position, origin) <= radius + enemy.hitRadius then
				Enemies.damage(enemy, amount, killer)
			end
		end
	end
end

local function effectPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		p[key] = value
	end
	p.Parent = folder
	return p
end

local function spawnArrow(enemy, target)
	local origin = enemy.part.Position + Vector3.new(0, 1.5, 0)
	local aim = target.hrp.Position + Vector3.new(0, 1, 0)
	local dir = (aim - origin).Unit
	local bolt = enemy.rangedBoltColor
	arrows[#arrows + 1] = {
		part = effectPart({
			Name = bolt and "FrostBolt" or "Arrow",
			Size = bolt and Vector3.new(0.55, 0.55, 2.2) or Vector3.new(0.3, 0.3, 2.6),
			CFrame = CFrame.lookAt(origin, aim),
			Color = bolt or Color3.fromRGB(240, 200, 120),
			Material = Enum.Material.Neon,
		}),
		dir = dir,
		speed = bolt and 48 or 58,
		damage = enemy.damage,
		source = enemy,
		life = 3.5,
	}
end

local function spawnFireball(enemy, target, spec)
	-- straight out of the middle head: the root's forward is -Z, and the three
	-- heads sit in front of the chest
	local origin = (enemy.part.CFrame * CFrame.new(0, 0.85, -3.4)).Position
	local aim = target.hrp.Position + Vector3.new(0, 1, 0)
	local dir = (aim - origin).Unit

	local ball = effectPart({
		Name = "Fireball",
		Size = Vector3.new(1.35, 1.35, 1.35),
		CFrame = CFrame.new(origin),
		Color = Color3.fromRGB(255, 150, 60),
		Material = Enum.Material.Neon,
	})
	ball.Shape = Enum.PartType.Ball

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 50)
	light.Range = 20
	light.Brightness = 2.4
	light.Parent = ball

	arrows[#arrows + 1] = {
		part = ball,
		dir = dir,
		speed = (spec and spec.speed) or 42,
		damage = (spec and spec.damage) or enemy.damage,
		source = enemy,
		life = 4,
	}
end

-- Green flash, beam and a real heal. Used by support enemies on their allies.
local function healAlly(source, target, amount)
	if not target.alive or not target.part then
		return
	end
	target.hp = math.min(target.maxHp, target.hp + amount)
	if target.fill then
		target.fill.Size = UDim2.fromScale(math.clamp(target.hp / target.maxHp, 0, 1), 1)
	end

	local healed = Color3.fromRGB(140, 255, 180)
	target.setTint(healed)
	task.delay(0.4, function()
		if target.alive then
			target.restoreTint()
		end
	end)

	local a = source.part.Position + Vector3.new(0, 2.4, 0)
	local b = target.part.Position + Vector3.new(0, 2.4, 0)
	local span = (b - a).Magnitude
	if span > 0.2 then
		local beam = effectPart({
			Name = "HealBeam",
			Size = Vector3.new(0.3, 0.3, span),
			CFrame = CFrame.lookAt(a + (b - a) * 0.5, b),
			Color = healed,
			Material = Enum.Material.Neon,
			Transparency = 0.15,
		})
		TweenService:Create(beam, TweenInfo.new(0.45), { Transparency = 1 }):Play()
		task.delay(0.6, function()
			if beam.Parent then
				beam:Destroy()
			end
		end)
	end
end

-- Support caster: heals the most hurt ally in range, and keeps its distance from
-- players instead of fighting. Kill it first or the room never empties.

local function spawnShockwave(enemy)
	local origin = enemy.part.Position
	shockwaves[#shockwaves + 1] = {
		part = effectPart({
			Name = "Shockwave",
			Size = Vector3.new(4, 1.6, 4),
			Shape = Enum.PartType.Ball,
			Position = Vector3.new(origin.X, 1.5, origin.Z),
			Color = Color3.fromRGB(255, 70, 60),
			Material = Enum.Material.Neon,
			Transparency = 0.55,
		}),
		radius = 3,
		speed = 34,
		maxRadius = 66,
		damage = enemy.damage * 1.4,
		source = enemy,
		hit = {},
		origin = Vector3.new(origin.X, 0, origin.Z),
	}
end

local function animateRig(enemy, dt)
	local rig = enemy.rig
	if not rig or not rig.rootJoint then
		return
	end
	local scale = enemy.scale or 1
	local moving = enemy.isMoving
	enemy.animPhase = enemy.animPhase + dt * (moving and 7 or 1.6)

	local stride = math.sin(enemy.animPhase)
	local step = math.abs(math.sin(enemy.animPhase * 2))

	-- Bob the whole body up and down on each step, lean into the walk, and roll
	-- slightly side to side. All of it goes through the root joint, so the part's
	-- real position (and the health bar) never drifts.
	local bob = moving and step * 0.13 * scale or math.sin(enemy.animPhase) * 0.02 * scale
	local lean = moving and 0.10 or 0
	local roll = moving and stride * 0.055 or 0
	local armSwing = moving and stride * 0.72 or stride * 0.05
	local kneeL = moving and math.max(0, -stride) * 0.5 or 0
	local kneeR = moving and math.max(0, stride) * 0.5 or 0

	if enemy.attackAnim > 0 then
		enemy.attackAnim = enemy.attackAnim - dt
		local t = 1 - math.max(enemy.attackAnim, 0) / 0.35
		local swing = math.sin(t * math.pi)
		armSwing = armSwing + swing * 1.5
		lean = lean + swing * 0.18
	end

	if (enemy.hitAnim or 0) > 0 then
		enemy.hitAnim = math.max(enemy.hitAnim - dt, 0)
		local k = enemy.hitAnim / 0.22
		lean = lean - k * 0.30
		bob = bob + k * 0.06 * scale
	end

	rig.rootJoint.motor.C0 = rig.rootJoint.rest
		* CFrame.new(0, bob + (enemy.float or 0), 0)
		* CFrame.Angles(-lean, 0, roll)
	rig.shoulderL.motor.C0 = rig.shoulderL.rest * CFrame.Angles(armSwing, 0, 0)
	rig.shoulderR.motor.C0 = rig.shoulderR.rest * CFrame.Angles(-armSwing, 0, 0)
	rig.hipL.motor.C0 = rig.hipL.rest * CFrame.Angles(stride * 0.62, 0, 0)
	rig.hipR.motor.C0 = rig.hipR.rest * CFrame.Angles(-stride * 0.62, 0, 0)
	rig.kneeL.motor.C0 = rig.kneeL.rest * CFrame.Angles(-kneeL, 0, 0)
	rig.kneeR.motor.C0 = rig.kneeR.rest * CFrame.Angles(-kneeR, 0, 0)
	rig.ankleL.motor.C0 = rig.ankleL.rest * CFrame.Angles(kneeL * 0.7, 0, 0)
	rig.ankleR.motor.C0 = rig.ankleR.rest * CFrame.Angles(kneeR * 0.7, 0, 0)
	rig.neck.motor.C0 = rig.neck.rest * CFrame.Angles(lean * 0.8, 0, -roll * 0.6)
end

-- Turns an enemy toward `dir` over a few frames instead of snapping to it.
-- Enemies used to rotate instantly on every frame, which is a big part of why
-- they read as sliding props rather than creatures.
local TURN_RATE = 7
local function faceAt(enemy, position, dir, dt)
	if dir.Magnitude < 0.001 then
		dir = Vector3.new(0, 0, 1)
	end
	local want = math.atan2(-dir.X, -dir.Z)
	local current = enemy.yaw or want
	local delta = (want - current + math.pi) % (math.pi * 2) - math.pi
	local step = math.clamp(delta, -TURN_RATE * dt, TURN_RATE * dt)
	enemy.yaw = current + step
	return CFrame.new(position) * CFrame.Angles(0, enemy.yaw, 0)
end

-- Is there solid arena geometry (wall, pillar, crate) on this line? Enemies and
-- players are excluded, so this only answers "is the world in the way".
-- Enemies move by setting CFrame, which ignores collision entirely - that is why
-- they used to stroll straight through pillars while the player could not.
local function blockedBy(from, direction, distance)
	if not folder then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local ignore = { folder }
	for _, target in ipairs(Enemies.targets or {}) do
		local character = target.player and target.player.Character
		if character then
			ignore[#ignore + 1] = character
		end
	end
	params.FilterDescendantsInstances = ignore
	return workspace:Raycast(from, direction * distance, params)
end

-- Step `distance` along `dir`, sliding along whatever is in the way instead of
-- walking through it. If the slide is blocked too, the enemy just stays put.
local function advance(pos, dir, distance)
	local hit = blockedBy(pos + dir * 1.2, dir, distance + 1.2)
	if not hit then
		return pos + dir * distance
	end
	local slide = dir - hit.Normal * dir:Dot(hit.Normal)
	slide = Vector3.new(slide.X, 0, slide.Z)
	if slide.Magnitude < 0.05 then
		slide = Vector3.new(-dir.Z, 0, dir.X)
	end
	slide = slide.Unit
	local stepped = pos + slide * distance
	if blockedBy(pos + slide * 0.8, slide, distance + 0.8) then
		return pos
	end
	return stepped
end

local function updateSupport(enemy, dt, target)
	local now = os.clock()
	local pos = enemy.part.Position
	enemy.isMoving = false

	if now > (enemy.nextHeal or 0) then
		enemy.nextHeal = now + (enemy.healCooldown or 2.6)
		local best = nil
		local bestFrac = 0.85
		for _, other in ipairs(list) do
			if other ~= enemy and other.alive and other.part and other.part.Parent then
				if flatDistance(other.part.Position, pos) <= (enemy.healRange or 32) then
					local frac = other.hp / math.max(other.maxHp, 1)
					if frac < bestFrac then
						best = other
						bestFrac = frac
					end
				end
			end
		end
		if best then
			enemy.attackAnim = 0.4
			healAlly(enemy, best, best.maxHp * (enemy.healShare or 0.2))
		end
	end

	if not target then
		return
	end
	local flat = Vector3.new(target.hrp.Position.X - pos.X, 0, target.hrp.Position.Z - pos.Z)	local dist = flat.Magnitude
	local dir = dist > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
	if dist < 20 then
		-- too close: back away
		enemy.isMoving = true
		local back = advance(pos, -dir, enemy.speed * dt)
		enemy.part.CFrame = faceAt(enemy, back, dir, dt)
	elseif dist > 34 then
		enemy.isMoving = true
		local ahead = advance(pos, dir, enemy.speed * dt)
		enemy.part.CFrame = faceAt(enemy, ahead, dir, dt)
	else
		enemy.part.CFrame = faceAt(enemy, pos, dir, dt)
	end
end

-- Forward declaration: the blind Warden uses the same boss specials, and its
-- update function is defined above them.
local bossSpecial

local function updateWarden(enemy, dt)
	local now = os.clock()
	if enemy.frozenUntil and enemy.frozenUntil > now then
		enemy.isMoving = false
		enemy.restoreTint()
		return
	end

	local pos = enemy.part.Position
	local hearing = enemy.hearing or 70

	-- Hearing. Standing still is silent; walking is audible; sprinting carries
	-- further. Anything attack-shaped arrives through Enemies.emitNoise.
	local heard = nil
	for _, target in ipairs(Enemies.targets) do
		local hrp = target.hrp
		if hrp and hrp.Parent then
			local velocity = hrp.AssemblyLinearVelocity
			local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
			local dist = flatDistance(pos, hrp.Position)
			local loudness = speed > 3 and math.clamp(speed / 20, 0.6, 1.9) or 0
			-- crouching is silent: no footstep noise at all
			if target.crouched then
				loudness = 0
			end
			if loudness > 0 and dist <= hearing * loudness then
				heard = hrp.Position
			elseif dist <= 11 then
				heard = hrp.Position -- close enough to feel the footsteps
			end
		end
	end
	if (enemy.hearUntil or 0) > now and enemy.heardAt then
		heard = enemy.heardAt
	end

	if heard then
		if not enemy.alerted then
			enemy.alerted = true
			enemy.setTint(Color3.fromRGB(255, 210, 210))
			if Enemies.onWardenAlert then
				Enemies.onWardenAlert()
			end
			task.delay(0.5, function()
				if enemy.alive then
					enemy.restoreTint()
				end
			end)
		end
		enemy.heardAt = heard
		enemy.hearUntil = now + 4
	else
		enemy.alerted = false
		enemy.heardAt = nil
	end

	local goal = enemy.heardAt
	if goal then
		-- blind boss special: a roar that slams the floor when it has a fix on you
		if now > (enemy.nextSpecial or 0) then
			enemy.nextSpecial = now + (enemy.specialCooldown or 10)
			bossSpecial(enemy, nil)
		end
		local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
		local dist = flat.Magnitude
		local dir = dist > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
		if dist > (enemy.reach or 7) then
			enemy.isMoving = true
			local nextPos = advance(pos, dir, enemy.speed * dt)
			enemy.part.CFrame = faceAt(enemy, nextPos, dir, dt)
		else
			enemy.isMoving = false
			enemy.part.CFrame = faceAt(enemy, pos, dir, dt)
			if now > (enemy.nextMelee or 0) then
				enemy.nextMelee = now + 1.7
				enemy.attackAnim = 0.4
				-- a blind hammer slam: it hits the whole area it thinks you are in
				for _, target in ipairs(Enemies.targets) do
					if target.hrp and target.hrp.Parent and flatDistance(target.hrp.Position, pos) < 16 then
						if Enemies.onHitPlayer then
							Enemies.onHitPlayer(target.player, enemy.damage, enemy)
						end
					end
				end
				if Enemies.emitNoise then
					Enemies.emitNoise(pos, 2)
				end
			end
		end
	else
		-- nothing to hear: sweep the room slowly, hammer dragging
		enemy.isMoving = true
		if not enemy.patrolPoint or flatDistance(pos, enemy.patrolPoint) < 6 or now > (enemy.patrolUntil or 0) then
			local angle = rng:NextNumber(0, math.pi * 2)
			local radius = rng:NextNumber(12, 34)
			enemy.patrolPoint = pos + Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
			enemy.patrolUntil = now + rng:NextNumber(4, 7)
		end
		local flat = enemy.patrolPoint - pos
		flat = Vector3.new(flat.X, 0, flat.Z)
		local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
		enemy.part.CFrame = faceAt(enemy, advance(pos, dir, enemy.speed * 0.45 * dt), dir, dt)
	end
end

-- One signature move per boss, so no two fights feel the same. Dispatched on a
-- timer from updateBoss; each reuses the bolts, shocks and slams already here.
bossSpecial = function(enemy, target)
	local kind = enemy.kind
	local pos = enemy.part.Position

	if kind == "Boss" then
		-- Castle Ogre hurls a boulder
		if target then
			spawnFireball(enemy, target, { damage = enemy.damage * 0.75, speed = 36 })
		end
	elseif kind == "BoneLord" then
		-- Bone Lord sends a ring of bone spears outward and reanimates
		spawnShockwave(enemy)
		Enemies.spawn("Skeleton", pos + Vector3.new(8, 0, 0), 6)
		Enemies.spawn("Skeleton", pos - Vector3.new(8, 0, 0), 6)
	elseif kind == "StormSovereign" then
		-- lightning falls where each player is standing, after a beat
		for _, other in ipairs(Enemies.targets) do
			if other.hrp then
				local spot = other.hrp.Position
				task.delay(0.65, function()
					for _, hit in ipairs(Enemies.targets) do
						if hit.hrp and hit.hrp.Parent and flatDistance(hit.hrp.Position, spot) < 7 then
							if Enemies.onHitPlayer then
								Enemies.onHitPlayer(hit.player, enemy.damage, enemy)
							end
						end
					end
				end)
			end
		end
	elseif kind == "DrownedAbbot" then
		-- the tide drags everyone toward the Abbot
		for _, other in ipairs(Enemies.targets) do
			local hrp = other.hrp
			if hrp and hrp.Parent then
				local pull = Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z)
				if pull.Magnitude > 3 and pull.Magnitude < 44 then
					hrp.CFrame = hrp.CFrame + pull.Unit * 9
				end
			end
		end
		spawnShockwave(enemy)
	elseif kind == "BloodCount" then
		-- drinks: heals himself for every player he catches
		enemy.hp = math.min(enemy.maxHp, enemy.hp + enemy.maxHp * 0.06)
		if enemy.fill then
			enemy.fill.Size = UDim2.fromScale(math.clamp(enemy.hp / enemy.maxHp, 0, 1), 1)
		end
		for _, other in ipairs(Enemies.targets) do
			if other.hrp and other.hrp.Parent and flatDistance(other.hrp.Position, pos) < 20 then
				if Enemies.onHitPlayer then
					Enemies.onHitPlayer(other.player, enemy.damage * 0.7, enemy)
				end
			end
		end
	elseif kind == "AshenColossus" then
		-- three eruptions in a row
		spawnShockwave(enemy)
		task.delay(0.5, function()
			if enemy.alive then
				spawnShockwave(enemy)
			end
		end)
		task.delay(1.0, function()
			if enemy.alive then
				spawnShockwave(enemy)
			end
		end)
	elseif kind == "AncientTreant" then
		-- roots: pins everyone standing near the treant
		for _, other in ipairs(Enemies.targets) do
			local hrp = other.hrp
			if hrp and hrp.Parent and flatDistance(hrp.Position, pos) < 30 then
				local humanoid = other.player.Character and other.player.Character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					local base = humanoid.WalkSpeed
					humanoid.WalkSpeed = 0
					task.delay(1.6, function()
						if humanoid.Parent then
							humanoid.WalkSpeed = base
						end
					end)
				end
			end
		end
	elseif kind == "IronAutomaton" then
		-- gear storm: two waves, offset
		spawnShockwave(enemy)
		task.delay(0.7, function()
			if enemy.alive then
				spawnShockwave(enemy)
			end
		end)
	elseif kind == "VoidHerald" then
		-- the rift folds: everything near the Herald is dragged in and cut
		for _, other in ipairs(Enemies.targets) do
			local hrp = other.hrp
			if hrp and hrp.Parent then
				local pull = Vector3.new(pos.X - hrp.Position.X, 0, pos.Z - hrp.Position.Z)
				if pull.Magnitude < 48 and pull.Magnitude > 2 then
					hrp.CFrame = hrp.CFrame + pull.Unit * 12
				end
			end
		end
		if Enemies.onHitPlayer then
			for _, other in ipairs(Enemies.targets) do
				if other.hrp and other.hrp.Parent and flatDistance(other.hrp.Position, pos) < 10 then
					Enemies.onHitPlayer(other.player, enemy.damage * 0.8, enemy)
				end
			end
		end
	elseif kind == "IceWarden" then
		spawnShockwave(enemy)
	end
end

local function updateBoss(enemy, dt, target)
	local now = os.clock()
	if enemy.frozenUntil and enemy.frozenUntil > now then
		enemy.isMoving = false
		enemy.restoreTint()
		return
	end
	local hpFrac = enemy.hp / enemy.maxHp

	if target and now > (enemy.nextSpecial or 0) then
		enemy.nextSpecial = now + (enemy.specialCooldown or 9)
		bossSpecial(enemy, target)
	end

	for index, threshold in ipairs({ 0.66, 0.33 }) do
		if not enemy.summoned[index] and hpFrac <= threshold then
			enemy.summoned[index] = true
			local center = enemy.part.Position
			for i = 1, 3 do
				local angle = (i / 3) * math.pi * 2
				Enemies.spawn("Skeleton", center + Vector3.new(math.cos(angle) * 12, 0, math.sin(angle) * 12), 4)
			end
			if Enemies.onBossSummon then
				Enemies.onBossSummon()
			end
		end
	end

	enemy.slamTimer = enemy.slamTimer - dt

	if enemy.state == "chase" or enemy.state == "charge" then
		enemy.restoreTint()
	end

	if enemy.state == "chase" then
		enemy.stateTimer = enemy.stateTimer - dt
		if target then
			local goal = target.hrp.Position
			local flat = Vector3.new(goal.X - enemy.part.Position.X, 0, goal.Z - enemy.part.Position.Z)
			if flat.Magnitude > 5 then
				local dir = flat.Unit
				enemy.isMoving = true
				enemy.part.CFrame = CFrame.lookAt(
					enemy.part.Position + dir * enemy.speed * dt,
					enemy.part.Position + dir * enemy.speed * dt + dir
				)
			end
			if flat.Magnitude < enemy.reach + 8 and now > enemy.nextMelee then
				enemy.nextMelee = now + 1.1
				enemy.attackAnim = 0.35
				if Enemies.onHitPlayer then
					Enemies.onHitPlayer(target.player, enemy.damage, enemy)
				end
			end
		end
		if enemy.slamTimer <= 0 then
			enemy.state = "slamTele"
			enemy.stateTimer = 1.2
			enemy.slamTimer = 9
		elseif enemy.stateTimer <= 0 then
			enemy.state = "chargeTele"
			enemy.stateTimer = 1.1
			if target then
				local flat = target.hrp.Position - enemy.part.Position
				enemy.chargeDir = Vector3.new(flat.X, 0, flat.Z).Unit
			end
		end
	elseif enemy.state == "slamTele" then
		enemy.stateTimer = enemy.stateTimer - dt
		local blink = (math.floor(now * 10) % 2 == 0)
		if blink then
			enemy.setTint(Color3.fromRGB(255, 90, 50))
		else
			enemy.restoreTint()
		end
		enemy.part.CFrame = CFrame.new(enemy.part.Position) * CFrame.Angles(0, now * 2, 0)
		if enemy.stateTimer <= 0 then
			enemy.restoreTint()
			spawnShockwave(enemy)
			enemy.state = "chase"
			enemy.stateTimer = 4
		end
	elseif enemy.state == "chargeTele" then
		enemy.stateTimer = enemy.stateTimer - dt
		local blink = (math.floor(now * 12) % 2 == 0)
		if blink then
			enemy.setTint(Color3.fromRGB(255, 240, 200))
		else
			enemy.restoreTint()
		end
		if target then
			local flat = target.hrp.Position - enemy.part.Position
			enemy.chargeDir = Vector3.new(flat.X, 0, flat.Z).Unit
		end
		if enemy.stateTimer <= 0 then
			enemy.restoreTint()
			enemy.state = "charge"
			enemy.stateTimer = 1.2
			enemy.nextMelee = now + 0.4
		end
	elseif enemy.state == "charge" then
		enemy.stateTimer = enemy.stateTimer - dt
		local step = enemy.chargeDir * 46 * dt
		local newPos = enemy.part.Position + step
		enemy.isMoving = true
		if blockedBy(enemy.part.Position, enemy.chargeDir, step.Magnitude + 2) then
			-- charged into a wall: stop the charge instead of passing through
			enemy.restoreTint()
			enemy.state = "chase"
			enemy.stateTimer = 3
		else
			enemy.part.CFrame = CFrame.lookAt(newPos, newPos + enemy.chargeDir)
		end
		if now > enemy.nextMelee then
			enemy.nextMelee = now + 0.45
			enemy.attackAnim = 0.35
			if Enemies.onHitPlayer then
				for _, other in ipairs(Enemies.targets) do
					if other.hrp and other.hrp.Parent then
						if flatDistance(other.hrp.Position, newPos) < 9 then
							Enemies.onHitPlayer(other.player, enemy.damage * 0.8, enemy)
						end
					end
				end
			end
		end
		if enemy.stateTimer <= 0 then
			enemy.state = "chase"
			enemy.stateTimer = 4.5
		end
	end
end

function Enemies.update(dt)
	local now = os.clock()

	for index = #arrows, 1, -1 do
		local arrow = arrows[index]
		if arrow.part and arrow.part.Parent and arrow.life > 0 then
			arrow.life = arrow.life - dt
			local travel = arrow.dir * arrow.speed * dt
			local wall = blockedBy(arrow.part.Position, arrow.dir, travel.Magnitude + 0.8)
			if wall then
				-- a pillar or wall stops the bolt instead of letting it through
				arrow.part:Destroy()
				table.remove(arrows, index)
			else
				local pos = arrow.part.Position + travel
				arrow.part.CFrame = CFrame.lookAt(pos, pos + arrow.dir)
				local hit = false
				for _, target in ipairs(Enemies.targets) do
					if target.hrp and target.hrp.Parent then
						if (target.hrp.Position - pos).Magnitude < 3.4 then
							hit = true
							if Enemies.onHitPlayer then
								Enemies.onHitPlayer(target.player, arrow.damage, arrow.source)
							end
							break
						end
					end
				end
				if hit or arrow.life <= 0 then
					arrow.part:Destroy()
					table.remove(arrows, index)
				end
			end
		else
			if arrow.part and arrow.part.Parent then
				arrow.part:Destroy()
			end
			table.remove(arrows, index)
		end
	end

	for index = #shockwaves, 1, -1 do
		local wave = shockwaves[index]
		if wave.part and wave.part.Parent then
			wave.radius = wave.radius + wave.speed * dt
			local size = wave.radius * 2
			wave.part.Size = Vector3.new(size, 2.2, size)
			for _, target in ipairs(Enemies.targets) do
				if target.hrp and target.hrp.Parent and not wave.hit[target.player] then
					local dist = flatDistance(target.hrp.Position, wave.origin)
					if math.abs(dist - wave.radius) < 5 then
						wave.hit[target.player] = true
						if Enemies.onHitPlayer then
							Enemies.onHitPlayer(target.player, wave.damage, wave.source)
						end
					end
				end
			end
			if wave.radius >= wave.maxRadius then
				wave.part:Destroy()
				table.remove(shockwaves, index)
			end
		else
			table.remove(shockwaves, index)
		end
	end

	for index = #list, 1, -1 do
		local enemy = list[index]
		if not enemy.alive then
			table.remove(list, index)
		elseif enemy.part and enemy.part.Parent then
			enemy.isMoving = false
			-- resolve a telegraphed melee hit: if you moved out of reach, it misses
			if enemy.pendingHit then
				if now >= enemy.pendingHit.at then
					local hit = enemy.pendingHit
					enemy.pendingHit = nil
					enemy.restoreTint()
					local character = hit.player and hit.player.Character
					local hrp = character and character:FindFirstChild("HumanoidRootPart")
					if hrp and enemy.part and flatDistance(hrp.Position, enemy.part.Position) <= (enemy.reach or 5) + 2.5 then
						if Enemies.onHitPlayer then
							Enemies.onHitPlayer(hit.player, hit.damage, enemy)
						end
					end
				end
			end

			-- knockback decays fast; bosses barely budge
			if enemy.knockback and enemy.knockback.Magnitude > 0.05 and (enemy.knockbackTime or 0) > 0 then
				enemy.knockbackTime = enemy.knockbackTime - dt
				local step = enemy.knockback * math.min(1, dt * 12)
				enemy.part.CFrame = CFrame.new(enemy.part.Position + step) * enemy.part.CFrame.Rotation
				enemy.knockback = enemy.knockback * 0.82
			end
			-- some dungeons make enemies heal themselves over time
			local rule = Config.ActiveRule
			if rule and rule.regen and enemy.hp < enemy.maxHp then
				enemy.hp = math.min(enemy.maxHp, enemy.hp + enemy.maxHp * rule.regen * dt)
				if enemy.fill then
					enemy.fill.Size = UDim2.fromScale(math.clamp(enemy.hp / enemy.maxHp, 0, 1), 1)
				end
			end
			local target, dist = nearestTarget(enemy.part.Position)
			if enemy.isBoss then
				if enemy.blind then
					updateWarden(enemy, dt)
				else
					updateBoss(enemy, dt, target)
				end
			elseif enemy.support and not (enemy.frozenUntil and enemy.frozenUntil > now) then
				updateSupport(enemy, dt, target)
			elseif target and not (enemy.frozenUntil and enemy.frozenUntil > now) then
				local pos = enemy.part.Position
				local goal = target.hrp.Position
				local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
				local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)
				local speed = enemy.speed
				if enemy.slowUntil and enemy.slowUntil > now then
					speed = speed * enemy.slowFactor
				end

				-- three-headed hound: spits a fireball out of the middle mouth while
				-- it closes the distance
				if enemy.fireball and dist < enemy.fireball.range and now > (enemy.nextFireball or 0) then
					enemy.nextFireball = now + enemy.fireball.cooldown
					enemy.attackAnim = 0.35
					spawnFireball(enemy, target, enemy.fireball)
				end

				if enemy.ranged then
					if dist < 22 then
						enemy.isMoving = true
						local back = advance(pos, -dir, speed * dt)
						enemy.part.CFrame = faceAt(enemy, back, dir, dt)
					elseif dist > 36 then
						enemy.isMoving = true
						local ahead = advance(pos, dir, speed * dt)
						enemy.part.CFrame = faceAt(enemy, ahead, dir, dt)
					else
						enemy.part.CFrame = faceAt(enemy, pos, dir, dt)
					end
					if now > enemy.nextShot then
						enemy.nextShot = now + 2.6
						enemy.attackAnim = 0.35
						spawnArrow(enemy, target)
					end
				else
					if dist > enemy.reach then
						enemy.isMoving = true
						local ahead = advance(pos, dir, speed * dt)
						enemy.part.CFrame = faceAt(enemy, ahead, dir, dt)
					else
						enemy.part.CFrame = faceAt(enemy, pos, dir, dt)
						if now > enemy.nextMelee and not enemy.pendingHit then
							enemy.nextMelee = now + 1.2
							enemy.attackAnim = 0.35
							-- wind-up: the hit lands after a beat, so it can be dodged
							local telegraph = (Config.Combat and Config.Combat.telegraphTime) or 0.3
							enemy.pendingHit = { at = now + telegraph, player = target.player, damage = enemy.damage }
							enemy.setTint(Color3.fromRGB(255, 190, 140))
						end
					end
				end
			end
			if enemy.rig and enemy.rig.legs then
				animateBeast(enemy, dt)
			else
				animateRig(enemy, dt)
			end
		end
	end
end

function Enemies.clear()
	for _, enemy in ipairs(list) do
		if enemy.model and enemy.model.Parent then
			enemy.model:Destroy()
		elseif enemy.part and enemy.part.Parent then
			enemy.part:Destroy()
		end
		enemy.alive = false
	end
	for _, arrow in ipairs(arrows) do
		if arrow.part and arrow.part.Parent then
			arrow.part:Destroy()
		end
	end
	for _, wave in ipairs(shockwaves) do
		if wave.part and wave.part.Parent then
			wave.part:Destroy()
		end
	end
	list = {}
	arrows = {}
	shockwaves = {}
end

return Enemies

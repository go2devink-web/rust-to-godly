-- Builds the sword the player carries (blade, guard, grip, pommel, glow) and swings it.
-- The sword is mounted on the torso, not the hand: the hand is driven by animations
-- and used to twist the blade into the ground. The torso stays upright and stable.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local Swords = {}

local swings = {}
-- Characters carrying a sword: { hand = <RightHand part> }. The carry pose is
-- rebuilt every frame from the hand's live position, so the blade stays upright
-- no matter what the arm animation is doing.
local holds = {}

local GUNMETAL_RIFLE = Color3.fromRGB(44, 46, 48)
local OLIVE_RIFLE = Color3.fromRGB(66, 78, 52)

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

local function findMount(character)
	return character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
end

-- The part a carried weapon hangs off: the right hand in R15, or the right arm in R6.
local function findHand(character)
	return character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
end

-- Whatever part the weapon's Motor6D lives on.
local function weaponMount(character)
	return findHand(character) or findMount(character)
end

-- Hand-held placement. The old code put the blade 4.8 studs in front of the chest
-- and 0.9 to the right, welded to the torso, which is why it looked like it was
-- growing out of the hip. Here the grip sits in the fist and the blade stands up
-- and tips forward, so the character is visibly carrying it.
-- The blade's centre is 4.6 studs above the grip, so the blade centre goes that
-- far along the blade axis from the hand.
local function heldBase(character, hand, hold, lean)
	local root = character:FindFirstChild("HumanoidRootPart")
	local bodyCF = root and root.CFrame or hand.CFrame
	local look = bodyCF.LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, 1)
	end
	flatLook = flatLook.Unit

	local yAxis = (Vector3.new(0, 1, 0) + flatLook * (lean or 0.34) + Vector3.new(-flatLook.Z, 0, flatLook.X) * 0.18).Unit
	local right = Vector3.new(-flatLook.Z, 0, flatLook.X)
	local xAxis = right - yAxis * right:Dot(yAxis)
	if xAxis.Magnitude < 0.01 then
		xAxis = Vector3.new(1, 0, 0)
	end
	xAxis = xAxis.Unit
	local zAxis = xAxis:Cross(yAxis)

	return CFrame.fromMatrix(hand.Position + yAxis * (hold or 4.6), xAxis, yAxis, zAxis)
end

-- The sword's shape in proportions, so the 4.8-stud sword and the 7.6-stud
-- greatsword are the same design at two sizes. `hold` is how far the fist sits
-- below the blade's centre - it must match where the grip is built.
local function swordSpec(bladeLen)
	local width = bladeLen * 0.225
	local guardY = bladeLen / 2 + bladeLen * 0.05
	local gripLen = bladeLen * 0.32
	local gripY = guardY + gripLen / 2
	return {
		len = bladeLen,
		width = width,
		thick = bladeLen * 0.075,
		guardY = guardY,
		guardH = bladeLen * 0.06,
		guardZ = width * 3.4,
		gripLen = gripLen,
		gripY = gripY,
		gripDia = bladeLen * 0.105,
		pommelY = guardY + gripLen + bladeLen * 0.05,
		hold = gripY,
	}
end

-- Builds the whole sword into `model` around `base` (the blade's centre) and
-- returns the blade. Everything is welded to the blade, so the Motor6D only has
-- to hold one part.
local function buildSwordModel(model, base, sword, tier, spec, trailColor, skin)
	local steel = (skin and skin.color) or sword.color
	local glow = (skin and skin.glow) or sword.glow
	local gold = Color3.fromRGB(224, 188, 96)
	local groove = steel:Lerp(Color3.new(0, 0, 0), 0.45)
	local leather = Color3.fromRGB(74, 48, 34)
	local bladeMaterial = (tier >= 2) and Enum.Material.Neon or Enum.Material.Metal

	local pieces = {}
	local function piece(name, size, cframe, color, material, shape)
		local p = newSwordPart({
			Name = name,
			Size = size,
			Color = color,
			Material = material or Enum.Material.Metal,
			CFrame = cframe,
		})
		if shape then
			p.Shape = shape
		end
		p.Parent = model
		pieces[#pieces + 1] = p
		return p
	end

	-- blade: one wide section, then three steps narrowing to the point
	local blade = piece("Blade",
		Vector3.new(spec.thick, spec.len * 0.52, spec.width),
		base * CFrame.new(0, -spec.len * 0.24, 0), steel, bladeMaterial)
	model.PrimaryPart = blade

	piece("BladeMid", Vector3.new(spec.thick * 0.94, spec.len * 0.18, spec.width * 0.88),
		base * CFrame.new(0, spec.len * 0.11, 0), steel, bladeMaterial)
	piece("BladeTip", Vector3.new(spec.thick * 0.88, spec.len * 0.14, spec.width * 0.72),
		base * CFrame.new(0, spec.len * 0.27, 0), steel, bladeMaterial)
	piece("BladeEdge", Vector3.new(spec.thick * 0.8, spec.len * 0.11, spec.width * 0.52),
		base * CFrame.new(0, spec.len * 0.395, 0), steel, bladeMaterial)
	piece("BladePoint", Vector3.new(spec.thick * 0.7, spec.len * 0.05, spec.width * 0.26),
		base * CFrame.new(0, spec.len * 0.475, 0), steel, bladeMaterial)

	-- fuller: a shallow rib down both faces of the wide section
	for _, side in ipairs({ -1, 1 }) do
		piece("Fuller", Vector3.new(spec.thick * 0.14, spec.len * 0.4, spec.width * 0.18),
			base * CFrame.new(side * spec.thick * 0.48, -spec.len * 0.24, 0), groove, Enum.Material.Metal)
	end

	if tier >= 2 then
		piece("Edge", Vector3.new(spec.thick * 1.08, spec.len * 0.5, spec.width * 0.08),
			base * CFrame.new(0, -spec.len * 0.24, 0), glow, Enum.Material.Neon)

		local light = Instance.new("PointLight")
		light.Color = glow
		light.Range = 10 + tier * 4
		light.Brightness = 0.8 + tier * 0.5
		light.Parent = blade
	end

	-- crossguard: a block with two quillons that angle up and out
	piece("Guard", Vector3.new(spec.thick * 2, spec.guardH, spec.width * 1.1),
		base * CFrame.new(0, -spec.guardY, 0), gold, Enum.Material.Metal)
	for _, side in ipairs({ -1, 1 }) do
		piece("Quillon", Vector3.new(spec.thick * 1.5, spec.guardH * 0.8, spec.guardZ * 0.55),
			base * CFrame.new(0, -spec.guardY, side * spec.guardZ * 0.24)
				* CFrame.Angles(math.rad(-side * 14), 0, 0),
			gold, Enum.Material.Metal)
	end

	-- grip: a leather-wrapped cylinder with three bands
	piece("Grip", Vector3.new(spec.gripLen, spec.gripDia, spec.gripDia),
		base * CFrame.new(0, -spec.gripY, 0) * CFrame.Angles(0, 0, math.rad(90)),
		leather, Enum.Material.Wood, Enum.PartType.Cylinder)
	for i = 1, 3 do
		local offset = (i - 2) * spec.gripLen * 0.27
		piece("GripBand", Vector3.new(spec.gripLen * 0.11, spec.gripDia * 1.3, spec.gripDia * 1.3),
			base * CFrame.new(0, -spec.gripY + offset, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(46, 30, 22), Enum.Material.Fabric, Enum.PartType.Cylinder)
	end

	-- pommel, with a glowing stone on the fancier swords
	piece("Pommel", Vector3.new(spec.len * 0.07, spec.gripDia * 1.55, spec.gripDia * 1.55),
		base * CFrame.new(0, -spec.pommelY, 0) * CFrame.Angles(0, 0, math.rad(90)),
		gold, Enum.Material.Metal, Enum.PartType.Cylinder)
	if tier >= 3 then
		piece("PommelGem", Vector3.new(spec.len * 0.1, spec.len * 0.1, spec.len * 0.1),
			base * CFrame.new(0, -spec.pommelY - spec.len * 0.05, 0),
			glow, Enum.Material.Neon, Enum.PartType.Ball)
	end

	for _, p in ipairs(pieces) do
		if p ~= blade then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = blade
			weld.Part1 = p
			weld.Parent = p
		end
	end

	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, spec.len * 0.2, 0)
	top.Parent = blade

	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, -spec.len * 0.2, 0)
	bottom.Parent = blade

	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 0.16
	trail.MinLength = 0.2
	trail.Color = ColorSequence.new(trailColor)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Parent = blade

	return blade
end

-- Where the blade sits, relative to the torso: out in front, slightly to the right,
-- tipped up so the tip clears the ground.
local function swordBase(mount, distance)
	local look = mount.CFrame.LookVector
	local right = mount.CFrame.RightVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, 1)
	end
	flatLook = flatLook.Unit
	local flatRight = Vector3.new(right.X, 0, right.Z)
	if flatRight.Magnitude < 0.01 then
		flatRight = Vector3.new(1, 0, 0)
	end
	flatRight = flatRight.Unit

	local yAxis = (flatLook * 0.94 + Vector3.new(0, 0.34, 0)).Unit
	local xAxis = flatRight - yAxis * flatRight:Dot(yAxis)
	if xAxis.Magnitude < 0.01 then
		xAxis = Vector3.new(1, 0, 0)
	end
	xAxis = xAxis.Unit
	local zAxis = xAxis:Cross(yAxis)

	local position = mount.Position
		+ flatLook * (distance or 4.6)
		+ flatRight * 0.9
		+ Vector3.new(0, 0.9, 0)

	return CFrame.fromMatrix(position, xAxis, yAxis, zAxis)
end

function Swords.remove(character)
	local old = character:FindFirstChild("EquippedSword")
	if old then
		old:Destroy()
	end
	local oldBow = character:FindFirstChild("EquippedBow")
	if oldBow then
		oldBow:Destroy()
	end
	local oldStaff = character:FindFirstChild("EquippedStaff")
	if oldStaff then
		oldStaff:Destroy()
	end
	local oldRobes = character:FindFirstChild("NecroRobes")
	if oldRobes then
		oldRobes:Destroy()
	end
	holds[character] = nil
	-- The sword motors live on the hand now, so destroying the blade leaves them
	-- behind. Drop any stale ones before the next equip creates a new one.
	for _, part in ipairs({ "RightHand", "Right Arm", "UpperTorso", "Torso", "HumanoidRootPart" }) do
		local holder = character:FindFirstChild(part)
		if holder then
			local motor = holder:FindFirstChild("SwordMotor")
			if motor then
				motor:Destroy()
			end
		end
	end
end

local bows = {}

-- A recurve bow, mounted on the torso like the sword. Fires straight ahead.
-- Blow a freshly built weapon up around its base CFrame. Called before the welds
-- are made, so a tier-5 bow is visibly a bigger bow.
local function scaleBuilt(model, base, factor)
	if not base or not factor or factor == 1 then
		return
	end
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			local relative = base:Inverse() * part.CFrame
			part.Size = part.Size * factor
			part.CFrame = base * CFrame.new(relative.Position * factor) * relative.Rotation
		end
	end
end

-- Recolour a class weapon with a bought skin: neon parts take the glow colour,
-- wood stays wood, everything else takes the skin colour.
local function applyWeaponSkin(model, skin)
	if not skin or not model then
		return
	end
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") then
			local isWood = part.Name:find("Shaft") or part.Name:find("Grip") or part.Name:find("Stock")
			if part.Material == Enum.Material.Neon then
				part.Color = skin.glow
			elseif not isWood then
				part.Color = skin.color
			end
			for _, child in ipairs(part:GetChildren()) do
				if child:IsA("PointLight") then
					child.Color = skin.glow
				end
			end
		end
	end
end

function Swords.equipBow(character, skinId, tier)
	Swords.remove(character)
	local mount = findMount(character)
	if not mount then
		return nil
	end

	local basePosition = mount.CFrame.Position
		+ mount.CFrame.LookVector * 2.2
		+ mount.CFrame.RightVector * 0.9
		+ Vector3.new(0, 0.9, 0)
	local base = CFrame.new(basePosition) * CFrame.Angles(0, math.rad(90), 0)

	local model = Instance.new("Model")
	model.Name = "EquippedBow"
	model.Parent = character

	local grip = newSwordPart({
		Name = "BowGrip",
		Size = Vector3.new(0.36, 1.3, 0.36),
		Color = Color3.fromRGB(104, 72, 46),
		Material = Enum.Material.Wood,
		CFrame = base,
	})
	grip.Parent = model
	model.PrimaryPart = grip
	scaleBuilt(model, base, 1 + math.max(0, (tier or 1) - 1) * 0.07)

	local topLimb = newSwordPart({
		Name = "BowTop",
		Size = Vector3.new(0.22, 1.7, 0.3),
		Color = Color3.fromRGB(120, 84, 52),
		Material = Enum.Material.Wood,
		CFrame = base * CFrame.new(0, 1.35, 0) * CFrame.Angles(math.rad(-12), 0, 0),
	})
	topLimb.Parent = model

	local bottomLimb = newSwordPart({
		Name = "BowBottom",
		Size = Vector3.new(0.22, 1.7, 0.3),
		Color = Color3.fromRGB(120, 84, 52),
		Material = Enum.Material.Wood,
		CFrame = base * CFrame.new(0, -1.35, 0) * CFrame.Angles(math.rad(12), 0, 0),
	})
	bottomLimb.Parent = model

	local string = newSwordPart({
		Name = "BowString",
		Size = Vector3.new(0.05, 3.7, 0.05),
		Color = Color3.fromRGB(240, 238, 230),
		Material = Enum.Material.Fabric,
		CFrame = base * CFrame.new(0, 0, 0.28),
	})
	string.Parent = model

	for _, part in ipairs({ topLimb, bottomLimb, string }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = grip
		weld.Part1 = part
		weld.Parent = part
	end

	local motor = Instance.new("Motor6D")
	motor.Name = "BowMotor"
	motor.Part0 = mount
	motor.Part1 = grip
	motor.C0 = mount.CFrame:Inverse() * base
	motor.C1 = CFrame.new()
	motor.Parent = mount

	bows[character] = { motor = motor, base = motor.C0 }
	applyWeaponSkin(model, skinId and Config.skinFor("bow", skinId) or nil)
	return model
end

function Swords.equipGreatsword(character, tier, skinId)
	Swords.remove(character)
	local hand = findHand(character)
	local mount = hand or findMount(character)
	if not mount then
		return nil
	end

	local sword = Config.swordForTier(tier)
	local skin = skinId and Config.skinFor(sword.id, skinId) or nil
	local spec = swordSpec(7.6)
	local base = hand and heldBase(character, hand, spec.hold) or swordBase(mount, 4.8)
	if hand then
		holds[character] = { hand = hand, hold = spec.hold }
	end
	local gripOffset = mount.CFrame:Inverse() * base
	local trailColor = sword.color:Lerp(Color3.new(1, 1, 1), 0.4)

	local model = Instance.new("Model")
	model.Name = "EquippedSword"
	model.Parent = character

	local blade = buildSwordModel(model, base, sword, tier, spec, trailColor, skin)

	local motor = Instance.new("Motor6D")
	motor.Name = "SwordMotor"
	motor.Part0 = mount
	motor.Part1 = blade
	motor.C0 = gripOffset
	motor.C1 = CFrame.new()
	motor.Parent = mount

	-- The arm animation loads a moment after the character spawns. Re-aim the weld
	-- once, after it settles, instead of every frame (which shook the blade).
	if hand then
		task.delay(0.45, function()
			if hand.Parent and motor.Parent then
				motor.C0 = hand.CFrame:Inverse() * heldBase(character, hand, spec.hold)
			end
		end)
	end

	return model
end
function Swords.equipAngelicArmor(character)
	local old = character:FindFirstChild("AngelicArmor")
	if old then
		old:Destroy()
	end

	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not head or not torso then
		return nil
	end

	local model = Instance.new("Model")
	model.Name = "AngelicArmor"
	model.Parent = character

	local function piece(parent, size, cframe, color)
		local part = newSwordPart({
			Name = "AngelPart",
			Size = size,
			Color = color,
			Material = Enum.Material.Neon,
			Transparency = 0.1,
			CFrame = parent.CFrame * cframe,
		})
		part.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parent
		weld.Part1 = part
		weld.Parent = part
		return part
	end

	for i = 1, 14 do
		local angle = (i / 14) * math.pi * 2
		piece(
			head,
			Vector3.new(1.0, 0.12, 0.12),
			CFrame.new(math.cos(angle) * 1.15, 1.25, math.sin(angle) * 1.15) * CFrame.Angles(0, -angle, 0),
			Color3.fromRGB(255, 235, 160)
		)
	end

	for _, side in ipairs({ -1, 1 }) do
		local wing = piece(
			torso,
			Vector3.new(0.22, 3.2, 1.9),
			CFrame.new(side * 1.0, 0.5, 0.75) * CFrame.Angles(0, side * math.rad(-18), side * math.rad(20)),
			Color3.fromRGB(245, 250, 255)
		)
		wing.Transparency = 0.4
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 245, 200)
	light.Range = 22
	light.Brightness = 1.5
	light.Parent = head

	return model
end

function Swords.equipAngelicGreatsword(character, tier, skinId)
	local model = Swords.equipGreatsword(character, tier, skinId)
	local blade = model and model:FindFirstChild("Blade")
	if blade then
		blade.Color = Color3.fromRGB(255, 245, 205)
		blade.Material = Enum.Material.Neon

		local light = blade:FindFirstChildOfClass("PointLight")
		if not light then
			light = Instance.new("PointLight")
			light.Parent = blade
		end
		light.Color = Color3.fromRGB(255, 245, 205)
		light.Range = 20
		light.Brightness = 2.2
	end
	return model
end

function Swords.equipNecroRobes(character)
	local oldRobes = character:FindFirstChild("NecroRobes")
	if oldRobes then
		oldRobes:Destroy()
	end

	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local lower = character:FindFirstChild("LowerTorso") or torso
	if not head or not torso then
		return nil
	end

	local model = Instance.new("Model")
	model.Name = "NecroRobes"
	model.Parent = character

	local robeColor = Color3.fromRGB(34, 28, 42)
	local innerColor = Color3.fromRGB(8, 6, 10)

	local function garment(name, size, parent, offset, color, material, transparency)
		local piece = newSwordPart({
			Name = name,
			Size = size,
			Color = color,
			Material = material or Enum.Material.Fabric,
			Transparency = transparency or 0,
			CFrame = parent.CFrame * offset,
		})
		piece.Parent = model
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = parent
		weld.Part1 = piece
		weld.Parent = piece
		return piece
	end

	local hood = garment("Hood", Vector3.new(2.05, 2.0, 2.1), head, CFrame.new(0, 0.1, 0.05), robeColor)
	garment("HoodInner", Vector3.new(1.55, 1.35, 0.2), hood, CFrame.new(0, -0.05, -0.85), innerColor, Enum.Material.SmoothPlastic)
	garment("HoodPoint", Vector3.new(0.7, 0.9, 0.7), hood, CFrame.new(0, 1.05, 0.15) * CFrame.Angles(math.rad(-18), 0, 0), robeColor)
	garment("Cloak", Vector3.new(2.3, 2.8, 0.25), torso, CFrame.new(0, 0.35, 0.62), robeColor)
	garment("ShoulderL", Vector3.new(0.7, 0.5, 1.1), torso, CFrame.new(-1.15, 1.0, 0), robeColor)
	garment("ShoulderR", Vector3.new(0.7, 0.5, 1.1), torso, CFrame.new(1.15, 1.0, 0), robeColor)
	garment("Skirt", Vector3.new(2.15, 2.0, 1.35), lower, CFrame.new(0, -1.0, 0), robeColor)

	return model
end

function Swords.equipScythe(character, skinId, tier)
	Swords.remove(character)
	local hand = findHand(character)
	local mount = hand or findMount(character)
	if not mount then
		return nil
	end

	local base = hand and heldBase(character, hand) or swordBase(mount, 3.6)
	if hand then
		holds[character] = { hand = hand }
	end

	local model = Instance.new("Model")
	model.Name = "EquippedScythe"
	model.Parent = character

	local shaft = newSwordPart({
		Name = "ScytheShaft",
		Size = Vector3.new(0.3, 7.4, 0.3),
		Color = Color3.fromRGB(48, 38, 34),
		Material = Enum.Material.Wood,
		CFrame = base,
	})
	shaft.Parent = model
	model.PrimaryPart = shaft
	scaleBuilt(model, base, 1 + math.max(0, (tier or 1) - 1) * 0.09)

	local blade = newSwordPart({
		Name = "ScytheBlade",
		Size = Vector3.new(0.2, 0.5, 3.2),
		Color = Color3.fromRGB(180, 255, 200),
		Material = Enum.Material.Neon,
		CFrame = base * CFrame.new(0, 3.4, -1.5) * CFrame.Angles(math.rad(-10), 0, 0),
	})
	blade.Parent = model

	local tip = newSwordPart({
		Name = "ScytheTip",
		Size = Vector3.new(0.2, 0.42, 1.3),
		Color = Color3.fromRGB(150, 240, 180),
		Material = Enum.Material.Neon,
		CFrame = base * CFrame.new(0, 2.9, -3.0) * CFrame.Angles(math.rad(-32), 0, 0),
	})
	tip.Parent = model

	local band = newSwordPart({
		Name = "ScytheBand",
		Size = Vector3.new(0.44, 0.7, 0.44),
		Color = Color3.fromRGB(40, 30, 46),
		Material = Enum.Material.Fabric,
		CFrame = base * CFrame.new(0, 1.2, 0),
	})
	band.Parent = model

	for _, part in ipairs({ blade, tip, band }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = shaft
		weld.Part1 = part
		weld.Parent = part
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(170, 255, 200)
	light.Range = 16
	light.Brightness = 1.3
	light.Parent = blade

	local motor = Instance.new("Motor6D")
	motor.Name = "SwordMotor"
	motor.Part0 = mount
	motor.Part1 = shaft
	motor.C0 = mount.CFrame:Inverse() * base
	motor.C1 = CFrame.new()
	motor.Parent = mount

	applyWeaponSkin(model, skinId and Config.skinFor("scythe", skinId) or nil)
	return model
end

function Swords.equipRifle(character, skinId)
	Swords.remove(character)
	local mount = findMount(character)
	if not mount then
		return nil
	end

	local basePosition = mount.CFrame.Position
		+ mount.CFrame.LookVector * 1.6
		+ mount.CFrame.RightVector * 0.85
		+ Vector3.new(0, 1.1, 0)
	local base = CFrame.new(basePosition) * CFrame.Angles(0, math.rad(-90), 0)

	local model = Instance.new("Model")
	model.Name = "EquippedRifle"
	model.Parent = character

	local receiver = newSwordPart({
		Name = "Receiver",
		Size = Vector3.new(0.35, 0.42, 1.9),
		Color = GUNMETAL_RIFLE,
		Material = Enum.Material.Metal,
		CFrame = base,
	})
	receiver.Parent = model
	model.PrimaryPart = receiver

	local barrel = newSwordPart({
		Name = "Barrel",
		Size = Vector3.new(0.16, 0.16, 1.7),
		Color = GUNMETAL_RIFLE,
		Material = Enum.Material.Metal,
		CFrame = base * CFrame.new(0, 0.06, -1.7),
	})
	barrel.Parent = model

	local stock = newSwordPart({
		Name = "Stock",
		Size = Vector3.new(0.3, 0.36, 1.0),
		Color = OLIVE_RIFLE,
		Material = Enum.Material.SmoothPlastic,
		CFrame = base * CFrame.new(0, -0.06, 1.2),
	})
	stock.Parent = model

	local magazine = newSwordPart({
		Name = "Magazine",
		Size = Vector3.new(0.24, 0.72, 0.34),
		Color = GUNMETAL_RIFLE,
		Material = Enum.Material.Metal,
		CFrame = base * CFrame.new(0, -0.46, 0.15) * CFrame.Angles(math.rad(8), 0, 0),
	})
	magazine.Parent = model

	local gripPart = newSwordPart({
		Name = "Grip",
		Size = Vector3.new(0.2, 0.5, 0.24),
		Color = GUNMETAL_RIFLE,
		Material = Enum.Material.SmoothPlastic,
		CFrame = base * CFrame.new(0, -0.38, 0.62),
	})
	gripPart.Parent = model

	local scope = newSwordPart({
		Name = "Scope",
		Size = Vector3.new(0.18, 0.18, 0.55),
		Color = GUNMETAL_RIFLE,
		Material = Enum.Material.Metal,
		CFrame = base * CFrame.new(0, 0.32, -0.2),
	})
	scope.Parent = model

	for _, part in ipairs({ barrel, stock, magazine, gripPart, scope }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = receiver
		weld.Part1 = part
		weld.Parent = part
	end

	local motor = Instance.new("Motor6D")
	motor.Name = "GunMotor"
	motor.Part0 = mount
	motor.Part1 = receiver
	motor.C0 = mount.CFrame:Inverse() * base
	motor.C1 = CFrame.new()
	motor.Parent = mount

	applyWeaponSkin(model, skinId and Config.skinFor("rifle", skinId) or nil)
	return model
end

function Swords.equipStaff(character, skinId)	Swords.remove(character)
	local mount = findMount(character)
	if not mount then
		return nil
	end

	local base = swordBase(mount, 3.0)

	local model = Instance.new("Model")
	model.Name = "EquippedStaff"
	model.Parent = character

	local shaft = newSwordPart({
		Name = "StaffShaft",
		Size = Vector3.new(0.32, 6.2, 0.32),
		Color = Color3.fromRGB(84, 58, 38),
		Material = Enum.Material.Wood,
		CFrame = base,
	})
	shaft.Parent = model
	model.PrimaryPart = shaft

	local orb = newSwordPart({
		Name = "StaffOrb",
		Size = Vector3.new(1.2, 1.2, 1.2),
		Color = Color3.fromRGB(170, 140, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.1,
		CFrame = base * CFrame.new(0, 3.4, 0),
	})
	orb.Parent = model

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(170, 140, 255)
	light.Range = 18
	light.Brightness = 1.6
	light.Parent = orb

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = shaft
	weld.Part1 = orb
	weld.Parent = orb

	local motor = Instance.new("Motor6D")
	motor.Name = "StaffMotor"
	motor.Part0 = mount
	motor.Part1 = shaft
	motor.C0 = mount.CFrame:Inverse() * base
	motor.C1 = CFrame.new()
	motor.Parent = mount

	applyWeaponSkin(model, skinId and Config.skinFor("staff", skinId) or nil)
	return model
end

function Swords.bowRecoil(character)	local state = bows[character]
	if not state or not state.motor.Parent then
		return
	end
	state.motor.C0 = state.base * CFrame.new(0, 0, 0.3)
	TweenService:Create(state.motor, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		C0 = state.base,
	}):Play()
end

function Swords.equip(character, tier, skinId)
	Swords.remove(character)
	local hand = findHand(character)
	local mount = hand or findMount(character)
	if not mount then
		return nil
	end

	local sword = Config.swordForTier(tier)
	local skin = skinId and Config.skinFor(sword.id, skinId) or nil
	local spec = swordSpec(4.8)
	local base = hand and heldBase(character, hand, spec.hold) or swordBase(mount, 3.4)
	if hand then
		holds[character] = { hand = hand, hold = spec.hold }
	end
	local gripOffset = mount.CFrame:Inverse() * base
	local trailColor = sword.color:Lerp(Color3.new(1, 1, 1), 0.45)

	local model = Instance.new("Model")
	model.Name = "EquippedSword"
	model.Parent = character

	local blade = buildSwordModel(model, base, sword, tier, spec, trailColor, skin)

	local motor = Instance.new("Motor6D")
	motor.Name = "SwordMotor"
	motor.Part0 = mount
	motor.Part1 = blade
	motor.C0 = gripOffset
	motor.C1 = CFrame.new()
	motor.Parent = mount

	-- The arm animation loads a moment after the character spawns. Re-aim the weld
	-- once, after it settles, instead of every frame (which shook the blade).
	if hand then
		task.delay(0.45, function()
			if hand.Parent and motor.Parent then
				motor.C0 = hand.CFrame:Inverse() * heldBase(character, hand, spec.hold)
			end
		end)
	end

	return model
end
-- Re-point the sword forward. Cheap safety net after a respawn.
function Swords.realign(character)
	local hand = findHand(character)
	local mount = hand or findMount(character)
	local model = character:FindFirstChild("EquippedSword")
	if not mount or not model then
		return
	end
	local motor = mount:FindFirstChild("SwordMotor")
	if not motor then
		return
	end
	if hand then
		local entry = holds[character]
		motor.C0 = hand.CFrame:Inverse() * heldBase(character, hand, entry and entry.hold)
	else
		motor.C0 = mount.CFrame:Inverse() * swordBase(mount, 3.4)
	end
	swings[mount] = nil
end

function Swords.swing(character, swingDuration, style)
	local mount = weaponMount(character)
	if not mount then
		return
	end
	local motor = mount:FindFirstChild("SwordMotor")
	if not motor then
		return
	end

	swings[mount] = {
		motor = motor,
		base = motor.C0,
		elapsed = 0,
		duration = swingDuration or Config.SwingDuration,
		style = style or "left",
	}
end

function Swords.update(dt)
	-- The sword's weld is set once when equipped (and re-set on tier change).
	-- Rebuilding it every frame from the hand's CFrame shook the blade, because the
	-- client animates the arm a frame ahead of the server.
	for mount, state in pairs(swings) do
		if not mount.Parent or not state.motor.Parent then
			swings[mount] = nil
		else
			state.elapsed = state.elapsed + dt
			local t = math.clamp(state.elapsed / state.duration, 0, 1)
			local arc = math.sin(t * math.pi)

			if state.style == "overhead" then
				-- raise the blade overhead, then chop straight down
				local pitch = math.rad(-120 + 160 * t)
				state.motor.C0 = state.base * CFrame.Angles(pitch, 0, math.rad(-6 + 12 * t))
			elseif state.style == "right" then
				-- the blade now pivots at the hand, so a roll about Z sweeps it across
				-- the body instead of spinning it around its own length
				local roll = math.rad(-105 + 210 * t)
				local pitch = math.rad(-16 * arc)
				state.motor.C0 = state.base * CFrame.Angles(pitch, 0, roll)
			else
				local roll = math.rad(105 - 210 * t)
				local pitch = math.rad(-16 * arc)
				state.motor.C0 = state.base * CFrame.Angles(pitch, 0, roll)
			end

			if t >= 1 then
				state.motor.C0 = state.base
				swings[mount] = nil
			end
		end
	end
end

return Swords

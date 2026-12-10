-- Medieval enemies built from little part models: goblins, skeletons, knights,
-- archers and the castle ogre boss. Each one has a body, head, eyes and a weapon.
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

local GOBLIN = Color3.fromRGB(112, 190, 108)
local GOBLIN_DARK = Color3.fromRGB(84, 150, 82)
local BONE = Color3.fromRGB(234, 230, 210)
local STEEL = Color3.fromRGB(178, 186, 200)
local DARK_STEEL = Color3.fromRGB(92, 98, 114)
local WOOD = Color3.fromRGB(96, 66, 42)
local OGRE = Color3.fromRGB(158, 118, 78)
local SHADOW = Color3.fromRGB(26, 22, 24)

local function newPiece(root, name, size, offset, color, material, transparency)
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
	piece.Color = color
	piece.Material = material or Enum.Material.Slate
	piece.Transparency = transparency or 0
	piece.CFrame = root.CFrame * offset
	piece.Parent = root.Parent

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = piece
	weld.Parent = piece

	return piece
end

local KINDS = {
	Goblin = {
		hp = 30,
		speed = 11,
		damage = 8,
		reward = 4,
		reach = 5.2,
		body = Vector3.new(3.2, 3, 2.6),
		color = GOBLIN,
		barHeight = 7,
		build = function(root)
			newPiece(root, "Head", Vector3.new(2.4, 2.2, 2.4), CFrame.new(0, 2.3, -0.1), GOBLIN_DARK)
			newPiece(root, "EarL", Vector3.new(0.4, 1.3, 0.7), CFrame.new(-1.3, 2.5, 0) * CFrame.Angles(0, 0, math.rad(20)), GOBLIN_DARK)
			newPiece(root, "EarR", Vector3.new(0.4, 1.3, 0.7), CFrame.new(1.3, 2.5, 0) * CFrame.Angles(0, 0, math.rad(-20)), GOBLIN_DARK)
			newPiece(root, "EyeL", Vector3.new(0.4, 0.4, 0.2), CFrame.new(-0.55, 2.45, -1.25), Color3.fromRGB(255, 240, 140), Enum.Material.Neon)
			newPiece(root, "EyeR", Vector3.new(0.4, 0.4, 0.2), CFrame.new(0.55, 2.45, -1.25), Color3.fromRGB(255, 240, 140), Enum.Material.Neon)
			newPiece(root, "Club", Vector3.new(0.55, 2.9, 0.55), CFrame.new(1.85, 0.3, -0.5) * CFrame.Angles(0, 0, math.rad(22)), WOOD, Enum.Material.Wood)
			newPiece(root, "ClubHead", Vector3.new(0.95, 0.9, 0.95), CFrame.new(2.35, 1.55, -0.5) * CFrame.Angles(0, 0, math.rad(22)), WOOD, Enum.Material.Wood)
		end,
	},
	Skeleton = {
		hp = 55,
		speed = 9,
		damage = 12,
		reward = 7,
		reach = 5.6,
		body = Vector3.new(2.8, 3.2, 2),
		color = BONE,
		barHeight = 7.5,
		build = function(root)
			newPiece(root, "Head", Vector3.new(2.2, 2, 2.2), CFrame.new(0, 2.5, 0), BONE)
			newPiece(root, "Jaw", Vector3.new(1.7, 0.5, 1.5), CFrame.new(0, 1.3, -0.1), BONE)
			newPiece(root, "Rib1", Vector3.new(2.95, 0.3, 0.3), CFrame.new(0, 0.8, -1.02), DARK_STEEL)
			newPiece(root, "Rib2", Vector3.new(2.6, 0.3, 0.3), CFrame.new(0, 0.1, -1.02), DARK_STEEL)
			newPiece(root, "EyeL", Vector3.new(0.42, 0.42, 0.2), CFrame.new(-0.5, 2.6, -1.05), SHADOW)
			newPiece(root, "EyeR", Vector3.new(0.42, 0.42, 0.2), CFrame.new(0.5, 2.6, -1.05), SHADOW)
			newPiece(root, "RustyBlade", Vector3.new(0.26, 3.2, 0.5), CFrame.new(1.75, 0.7, -0.6) * CFrame.Angles(0, 0, math.rad(-18)), Color3.fromRGB(150, 132, 106), Enum.Material.Metal)
		end,
	},
	Knight = {
		hp = 150,
		speed = 6.2,
		damage = 18,
		reward = 14,
		reach = 6.6,
		body = Vector3.new(4.4, 5, 3.2),
		color = Color3.fromRGB(132, 62, 72),
		barHeight = 9.5,
		build = function(root)
			newPiece(root, "Helmet", Vector3.new(3.2, 2.4, 3.1), CFrame.new(0, 3.5, 0), STEEL, Enum.Material.Metal)
			newPiece(root, "Crest", Vector3.new(0.4, 1.8, 2.8), CFrame.new(0, 4.8, 0), Color3.fromRGB(224, 62, 62), Enum.Material.Neon)
			newPiece(root, "Visor", Vector3.new(2.3, 0.3, 0.25), CFrame.new(0, 3.55, -1.55), SHADOW)
			newPiece(root, "Shield", Vector3.new(2.9, 3.4, 0.45), CFrame.new(-2.7, 0.8, -0.6), DARK_STEEL, Enum.Material.Metal)
			newPiece(root, "Sword", Vector3.new(0.32, 3.9, 0.6), CFrame.new(2.75, 1, -0.7), STEEL, Enum.Material.Metal)
		end,
	},
	Archer = {
		hp = 42,
		speed = 6.8,
		damage = 12,
		reward = 9,
		body = Vector3.new(3.2, 3.8, 2.2),
		color = Color3.fromRGB(214, 178, 132),
		barHeight = 8,
		ranged = true,
		build = function(root)
			newPiece(root, "Cloak", Vector3.new(3.6, 2.2, 2.6), CFrame.new(0, 1.3, 0.3), Color3.fromRGB(60, 92, 66), Enum.Material.Fabric)
			newPiece(root, "Head", Vector3.new(2.2, 1.9, 2.2), CFrame.new(0, 3.2, 0), Color3.fromRGB(214, 178, 132))
			newPiece(root, "Hood", Vector3.new(2.8, 1.2, 2.6), CFrame.new(0, 4, 0.1), Color3.fromRGB(52, 80, 58), Enum.Material.Fabric)
			newPiece(root, "EyeL", Vector3.new(0.38, 0.38, 0.2), CFrame.new(-0.5, 3.25, -1.05), Color3.fromRGB(255, 236, 150), Enum.Material.Neon)
			newPiece(root, "EyeR", Vector3.new(0.38, 0.38, 0.2), CFrame.new(0.5, 3.25, -1.05), Color3.fromRGB(255, 236, 150), Enum.Material.Neon)
			newPiece(root, "Bow", Vector3.new(0.22, 3.7, 0.22), CFrame.new(1.7, 2, -0.7), WOOD, Enum.Material.Wood)
			newPiece(root, "String", Vector3.new(0.06, 3.5, 0.06), CFrame.new(1.55, 2, -1), Color3.fromRGB(240, 238, 230))
		end,
	},
	Boss = {
		hp = 2600,
		speed = 8,
		damage = 26,
		reward = 200,
		reach = 6,
		body = Vector3.new(13, 14, 10),
		color = OGRE,
		barHeight = 20,
		boss = true,
		build = function(root)
			newPiece(root, "Head", Vector3.new(8, 6, 7.5), CFrame.new(0, 9.5, -1), OGRE)
			newPiece(root, "HornL", Vector3.new(1.3, 3.4, 1.3), CFrame.new(-3.4, 12.6, -0.5) * CFrame.Angles(0, 0, math.rad(28)), BONE)
			newPiece(root, "HornR", Vector3.new(1.3, 3.4, 1.3), CFrame.new(3.4, 12.6, -0.5) * CFrame.Angles(0, 0, math.rad(-28)), BONE)
			newPiece(root, "EyeL", Vector3.new(1, 1, 0.4), CFrame.new(-2.1, 9.6, -4.4), Color3.fromRGB(255, 60, 50), Enum.Material.Neon)
			newPiece(root, "EyeR", Vector3.new(1, 1, 0.4), CFrame.new(2.1, 9.6, -4.4), Color3.fromRGB(255, 60, 50), Enum.Material.Neon)
			newPiece(root, "Belt", Vector3.new(13.3, 1.2, 10.3), CFrame.new(0, -3.5, 0), Color3.fromRGB(62, 46, 36), Enum.Material.Fabric)
			newPiece(root, "Club", Vector3.new(2.8, 11, 2.8), CFrame.new(7.6, 0.5, -1) * CFrame.Angles(0, 0, math.rad(18)), WOOD, Enum.Material.Wood)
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

local function nearestTarget(position)
	local best = nil
	local bestDist = math.huge
	for _, target in ipairs(Enemies.targets) do
		if target.hrp and target.hrp.Parent then
			local dist = (target.hrp.Position - position).Magnitude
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
	local hp = def.hp * (def.boss and 1 or growth)
	local size = def.body
	local groundY = 0.8
	local center = Vector3.new(position.X, groundY + size.Y / 2, position.Z)

	local model = Instance.new("Model")
	model.Name = kind

	local root = Instance.new("Part")
	root.Name = "Body"
	root.Size = size
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CanTouch = false
	root.Color = def.color
	root.Material = Enum.Material.Slate
	root.CFrame = CFrame.lookAt(center, center + Vector3.new(0, 0, 1))
	root.Parent = model
	model.PrimaryPart = root
	model.Parent = folder

	def.build(root)

	local light = Instance.new("PointLight")
	light.Color = def.boss and Color3.fromRGB(255, 90, 60) or def.color
	light.Range = def.boss and 55 or 14
	light.Brightness = def.boss and 2.2 or 0.5
	light.Parent = root

	local enemy = {
		kind = kind,
		model = model,
		part = root,
		fill = makeHealthBar(root, def.barHeight, def.boss),
		hp = hp,
		maxHp = hp,
		speed = def.speed,
		damage = def.damage,
		reward = def.reward,
		reach = def.reach or 5.5,
		ranged = def.ranged or false,
		isBoss = def.boss or false,
		hitRadius = math.max(size.X, size.Z) * 0.5 + 1,
		alive = true,
		nextMelee = 0,
		nextShot = os.clock() + 1.5,
		state = "chase",
		stateTimer = def.boss and 4 or 0,
		chargeDir = Vector3.new(0, 0, 1),
		slamTimer = def.boss and 7 or 0,
		summoned = {},
		baseColor = def.color,
		baseY = center.Y,
	}

	list[#list + 1] = enemy
	return enemy
end

local function removeEnemy(enemy)
	enemy.alive = false
	local root = enemy.part
	local model = enemy.model
	if root then
		deathBurst(root.Position, enemy.baseColor, math.max(root.Size.X, root.Size.Y) * 0.7)
	end
	if model and model.Parent then
		model:Destroy()
	elseif root and root.Parent then
		root:Destroy()
	end
end

function Enemies.damage(enemy, amount, killer)
	if not enemy or not enemy.alive then
		return
	end
	enemy.hp = enemy.hp - amount
	if enemy.fill then
		enemy.fill.Size = UDim2.fromScale(math.clamp(enemy.hp / enemy.maxHp, 0, 1), 1)
	end
	if enemy.hp <= 0 then
		removeEnemy(enemy)
		if Enemies.onKill then
			Enemies.onKill(enemy, killer)
		end
	end
end

function Enemies.damageInRadius(origin, radius, amount, killer)
	for _, enemy in ipairs(list) do
		if enemy.alive then
			local offset = enemy.part.Position - origin
			if offset.Magnitude <= radius + enemy.hitRadius then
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
	arrows[#arrows + 1] = {
		part = effectPart({
			Name = "Arrow",
			Size = Vector3.new(0.3, 0.3, 2.6),
			CFrame = CFrame.lookAt(origin, aim),
			Color = Color3.fromRGB(240, 200, 120),
			Material = Enum.Material.Neon,
		}),
		dir = dir,
		speed = 58,
		damage = enemy.damage,
		life = 3.5,
	}
end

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
		hit = {},
		origin = Vector3.new(origin.X, 0, origin.Z),
	}
end

local function updateBoss(enemy, dt, target)
	local now = os.clock()
	local hpFrac = enemy.hp / enemy.maxHp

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
		enemy.part.Color = enemy.baseColor
	end

	if enemy.state == "chase" then
		enemy.stateTimer = enemy.stateTimer - dt
		if target then
			local goal = target.hrp.Position
			local flat = Vector3.new(goal.X - enemy.part.Position.X, 0, goal.Z - enemy.part.Position.Z)
			if flat.Magnitude > 5 then
				local dir = flat.Unit
				enemy.part.CFrame = CFrame.lookAt(
					enemy.part.Position + dir * enemy.speed * dt,
					enemy.part.Position + dir * enemy.speed * dt + dir
				)
			end
			if flat.Magnitude < enemy.reach + 8 and now > enemy.nextMelee then
				enemy.nextMelee = now + 1.1
				if Enemies.onHitPlayer then
					Enemies.onHitPlayer(target.player, enemy.damage)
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
		enemy.part.Color = blink and Color3.fromRGB(255, 90, 50) or enemy.baseColor
		enemy.part.CFrame = CFrame.new(enemy.part.Position) * CFrame.Angles(0, now * 2, 0)
		if enemy.stateTimer <= 0 then
			enemy.part.Color = enemy.baseColor
			spawnShockwave(enemy)
			enemy.state = "chase"
			enemy.stateTimer = 4
		end
	elseif enemy.state == "chargeTele" then
		enemy.stateTimer = enemy.stateTimer - dt
		local blink = (math.floor(now * 12) % 2 == 0)
		enemy.part.Color = blink and Color3.fromRGB(255, 240, 200) or enemy.baseColor
		if target then
			local flat = target.hrp.Position - enemy.part.Position
			enemy.chargeDir = Vector3.new(flat.X, 0, flat.Z).Unit
		end
		if enemy.stateTimer <= 0 then
			enemy.part.Color = enemy.baseColor
			enemy.state = "charge"
			enemy.stateTimer = 1.2
			enemy.nextMelee = now + 0.4
		end
	elseif enemy.state == "charge" then
		enemy.stateTimer = enemy.stateTimer - dt
		local step = enemy.chargeDir * 46 * dt
		local newPos = enemy.part.Position + step
		enemy.part.CFrame = CFrame.lookAt(newPos, newPos + enemy.chargeDir)
		if now > enemy.nextMelee then
			enemy.nextMelee = now + 0.45
			if Enemies.onHitPlayer then
				for _, other in ipairs(Enemies.targets) do
					if other.hrp and other.hrp.Parent then
						if (other.hrp.Position - newPos).Magnitude < 9 then
							Enemies.onHitPlayer(other.player, enemy.damage * 0.8)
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
			local pos = arrow.part.Position + arrow.dir * arrow.speed * dt
			arrow.part.CFrame = CFrame.lookAt(pos, pos + arrow.dir)
			local hit = false
			for _, target in ipairs(Enemies.targets) do
				if target.hrp and target.hrp.Parent then
					if (target.hrp.Position - pos).Magnitude < 3.4 then
						hit = true
						if Enemies.onHitPlayer then
							Enemies.onHitPlayer(target.player, arrow.damage)
						end
						break
					end
				end
			end
			if hit or arrow.life <= 0 then
				arrow.part:Destroy()
				table.remove(arrows, index)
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
					local flat = target.hrp.Position - wave.origin
					local dist = Vector3.new(flat.X, 0, flat.Z).Magnitude
					if math.abs(dist - wave.radius) < 5 then
						wave.hit[target.player] = true
						if Enemies.onHitPlayer then
							Enemies.onHitPlayer(target.player, wave.damage)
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
			local target, dist = nearestTarget(enemy.part.Position)
			if enemy.isBoss then
				updateBoss(enemy, dt, target)
			elseif target then
				local pos = enemy.part.Position
				local goal = target.hrp.Position
				local flat = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z)
				local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, 1)

				if enemy.ranged then
					if dist < 22 then
						local back = pos - dir * enemy.speed * dt
						enemy.part.CFrame = CFrame.lookAt(back, back + dir)
					elseif dist > 36 then
						local ahead = pos + dir * enemy.speed * dt
						enemy.part.CFrame = CFrame.lookAt(ahead, ahead + dir)
					else
						enemy.part.CFrame = CFrame.lookAt(pos, pos + dir)
					end
					if now > enemy.nextShot then
						enemy.nextShot = now + 2.6
						spawnArrow(enemy, target)
					end
				else
					if dist > enemy.reach then
						local ahead = pos + dir * enemy.speed * dt
						enemy.part.CFrame = CFrame.lookAt(ahead, ahead + dir)
					else
						enemy.part.CFrame = CFrame.lookAt(pos, pos + dir)
						if now > enemy.nextMelee then
							enemy.nextMelee = now + 0.95
							if Enemies.onHitPlayer then
								Enemies.onHitPlayer(target.player, enemy.damage)
							end
						end
					end
				end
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

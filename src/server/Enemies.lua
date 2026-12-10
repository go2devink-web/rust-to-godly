-- Medieval enemies: goblins, skeletons, knights, archers, and the castle ogre boss.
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

local KINDS = {
	Goblin = {
		hp = 30,
		speed = 11,
		damage = 8,
		size = Vector3.new(3.6, 4.2, 3.6),
		color = Color3.fromRGB(112, 190, 108),
		reward = 4,
		reach = 5.2,
	},
	Skeleton = {
		hp = 55,
		speed = 9,
		damage = 12,
		size = Vector3.new(3.8, 5.4, 3.8),
		color = Color3.fromRGB(228, 226, 208),
		reward = 7,
		reach = 5.6,
	},
	Knight = {
		hp = 150,
		speed = 6.2,
		damage = 18,
		size = Vector3.new(5.6, 7, 5.6),
		color = Color3.fromRGB(140, 62, 74),
		reward = 14,
		reach = 6.6,
	},
	Archer = {
		hp = 42,
		speed = 6.8,
		damage = 12,
		size = Vector3.new(3.8, 5.2, 3.8),
		color = Color3.fromRGB(214, 176, 92),
		reward = 9,
		ranged = true,
	},
	Boss = {
		hp = 2600,
		speed = 8,
		damage = 26,
		size = Vector3.new(16, 20, 16),
		color = Color3.fromRGB(154, 84, 52),
		reward = 200,
		boss = true,
	},
}

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		p[key] = value
	end
	return p
end

local function makeHealthBar(part, height, boss)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HealthBar"
	billboard.Size = UDim2.fromOffset(boss and 140 or 54, boss and 14 or 7)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, height / 2 + 2.4, 0)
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
		if enemy.alive and enemy.kind == "Boss" then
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
	local scale = def.boss and 1 or growth
	local hp = def.hp * scale
	local size = def.size
	local part = newPart({
		Name = kind,
		Size = size,
		Position = position + Vector3.new(0, size.Y / 2 + 0.4, 0),
		Color = def.color,
		Material = def.boss and Enum.Material.Neon or Enum.Material.Slate,
	})
	part.Transparency = def.boss and 0.05 or 0
	part.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = def.color
	light.Range = def.boss and 50 or 16
	light.Brightness = def.boss and 3 or 0.8
	light.Parent = part

	local enemy = {
		kind = kind,
		part = part,
		fill = makeHealthBar(part, size.Y, def.boss),
		hp = hp,
		maxHp = hp,
		speed = def.speed,
		damage = def.damage,
		reward = def.reward,
		reach = def.reach or 5.5,
		ranged = def.ranged or false,
		isBoss = def.boss or false,
		hitRadius = size.X * 0.5 + 1,
		alive = true,
		nextMelee = 0,
		nextShot = os.clock() + 1.5,
		state = "chase",
		stateTimer = def.boss and 4 or 0,
		chargeDir = Vector3.new(0, 0, 1),
		slamTimer = def.boss and 7 or 0,
		summoned = {},
		baseY = position.Y + size.Y / 2 + 0.4,
		baseColor = def.color,
	}

	list[#list + 1] = enemy
	return enemy
end

local function removeEnemy(enemy)
	enemy.alive = false
	local part = enemy.part
	if part and part.Parent then
		TweenService:Create(part, TweenInfo.new(0.3), {
			Size = part.Size * 1.4,
			Transparency = 1,
		}):Play()
		task.delay(0.35, function()
			if part and part.Parent then
				part:Destroy()
			end
		end)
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

local function spawnArrow(enemy, target)
	local origin = enemy.part.Position + Vector3.new(0, 1.5, 0)
	local aim = target.hrp.Position + Vector3.new(0, 1, 0)
	local dir = (aim - origin).Unit
	local arrow = newPart({
		Name = "Arrow",
		Size = Vector3.new(0.3, 0.3, 2.6),
		CFrame = CFrame.lookAt(origin, aim),
		Color = Color3.fromRGB(240, 200, 120),
		Material = Enum.Material.Neon,
	})
	arrow.Parent = folder

	arrows[#arrows + 1] = {
		part = arrow,
		dir = dir,
		speed = 58,
		damage = enemy.damage,
		life = 3.5,
	}
end

local function spawnShockwave(enemy)
	local origin = enemy.part.Position
	local ring = newPart({
		Name = "Shockwave",
		Size = Vector3.new(4, 1.6, 4),
		Shape = Enum.PartType.Ball,
		Position = Vector3.new(origin.X, 1.5, origin.Z),
		Color = Color3.fromRGB(255, 70, 60),
		Material = Enum.Material.Neon,
		Transparency = 0.55,
	})
	ring.Parent = folder

	shockwaves[#shockwaves + 1] = {
		part = ring,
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
				Enemies.spawn("Skeleton", center + Vector3.new(math.cos(angle) * 10, 0, math.sin(angle) * 10), 4)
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
		if enemy.part and enemy.part.Parent then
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

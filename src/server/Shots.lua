-- Projectiles fired by players: straight charged arrows and falling rain arrows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Enemies = require(script.Parent.Enemies)

local Shots = {}

local list = {}
local folder = nil
local rng = Random.new(777)

function Shots.init(parent)
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Shots"
	folder.Parent = parent
	list = {}
end

local function newShotPart(size, position, color, material)
	local part = Instance.new("Part")
	part.Name = "PlayerArrow"
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = material or Enum.Material.Neon
	part.Color = color
	part.CFrame = CFrame.new(position)
	part.Parent = folder
	return part
end

local function impact(position, color, radius)
	local burst = newShotPart(Vector3.new(2, 2, 2), position, color)
	burst.Shape = Enum.PartType.Ball
	burst.Transparency = 0.3
	TweenService:Create(burst, TweenInfo.new(0.25), {
		Size = Vector3.new(radius * 2, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	task.delay(0.3, function()
		if burst.Parent then
			burst:Destroy()
		end
	end)
end

-- Straight arrow (charged shot, hunter shot) or orb (mage spells).
function Shots.spawn(owner, origin, dir, opts)
	if not folder then
		return
	end
	local speed = opts.speed or 95
	local damage = opts.damage or 10
	local radius = opts.radius or 1.1
	local color = opts.color or Color3.fromRGB(255, 236, 150)
	local life = opts.life or 2.2
	local size = opts.size or Vector3.new(0.28, 0.28, 2.4)

	local part = newShotPart(size, origin, color)
	part.CFrame = CFrame.lookAt(origin, origin + dir.Unit)

	list[#list + 1] = {
		kind = "straight",
		owner = owner,
		part = part,
		dir = dir.Unit,
		speed = speed,
		damage = damage,
		radius = radius,
		splash = opts.splash,
		color = color,
		life = life,
	}
end

-- Meteor: a telegraph ring appears, then a huge orb falls onto the spot.
function Shots.spawnMeteor(owner, target, delay, radius, damage)
	if not folder then
		return
	end

	local telegraph = newShotPart(Vector3.new(radius * 2, 0.4, radius * 2), target + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 140, 60))
	telegraph.Shape = Enum.PartType.Ball
	telegraph.Transparency = 0.7
	TweenService:Create(telegraph, TweenInfo.new(math.max(delay, 0.2)), {
		Transparency = 0.3,
	}):Play()

	task.delay(delay, function()
		if telegraph.Parent then
			telegraph:Destroy()
		end
		if not folder then
			return
		end
		local start = target + Vector3.new(0, 46, 0)
		local part = newShotPart(Vector3.new(7, 7, 7), start, Color3.fromRGB(255, 150, 60))
		part.Shape = Enum.PartType.Ball
		list[#list + 1] = {
			kind = "meteor",
			owner = owner,
			part = part,
			dir = Vector3.new(0, -1, 0),
			speed = 130,
			damage = damage,
			radius = radius,
			splash = radius,
			color = Color3.fromRGB(255, 150, 60),
			life = 3,
			target = target,
		}
	end)
end

-- Arrow rain: arrows fall from the sky onto points around a center.
function Shots.spawnRain(owner, center, radius, count, damage)
	if not folder then
		return
	end
	for _ = 1, count do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = math.sqrt(rng:NextNumber()) * radius
		local target = Vector3.new(
			center.X + math.cos(angle) * dist,
			1.5,
			center.Z + math.sin(angle) * dist
		)
		local start = target + Vector3.new(0, 34, 0)
		local part = newShotPart(Vector3.new(0.26, 2.6, 0.26), start, Color3.fromRGB(150, 240, 255))
		part.CFrame = CFrame.lookAt(start, target)

		list[#list + 1] = {
			kind = "rain",
			owner = owner,
			part = part,
			dir = Vector3.new(0, -1, 0),
			speed = 62 + rng:NextNumber() * 18,
			damage = damage,
			radius = 4.6,
			color = Color3.fromRGB(150, 240, 255),
			life = 3,
			target = target,
		}
	end
end

function Shots.clear()
	for _, shot in ipairs(list) do
		if shot.part and shot.part.Parent then
			shot.part:Destroy()
		end
	end
	list = {}
end

function Shots.update(dt)
	for index = #list, 1, -1 do
		local shot = list[index]
		if not shot.part or not shot.part.Parent then
			table.remove(list, index)
		else
			shot.life = shot.life - dt
			local position = shot.part.Position + shot.dir * shot.speed * dt
			shot.part.CFrame = CFrame.lookAt(position, position + shot.dir)

			if shot.kind == "rain" or shot.kind == "meteor" then
				if position.Y <= shot.target.Y + 0.6 or shot.life <= 0 then
					Enemies.damageInRadius(shot.target, shot.radius, shot.damage, shot.owner)
					impact(shot.target, shot.color, shot.radius)
					shot.part:Destroy()
					table.remove(list, index)
				end
			else
				local hitEnemy = nil
				for _, enemy in ipairs(Enemies.list()) do
					if enemy.alive and (enemy.part.Position - position).Magnitude <= enemy.hitRadius + shot.radius then
						hitEnemy = enemy
						break
					end
				end

				if hitEnemy then
					if shot.splash then
						Enemies.damageInRadius(position, shot.splash, shot.damage, shot.owner)
					else
						Enemies.damage(hitEnemy, shot.damage, shot.owner)
					end
					impact(position, shot.color, shot.splash or 2.4)
					shot.part:Destroy()
					table.remove(list, index)
				elseif shot.life <= 0 then
					if shot.splash then
						Enemies.damageInRadius(position, shot.splash, shot.damage, shot.owner)
						impact(position, shot.color, shot.splash)
					end
					shot.part:Destroy()
					table.remove(list, index)
				end
			end
		end
	end
end

return Shots

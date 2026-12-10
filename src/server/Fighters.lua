-- One "fighter" per player: stats, sword, swing, dash, spin, slam, rally.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"))
local Swords = require(script.Parent.Swords)
local Enemies = require(script.Parent.Enemies)

local Fighters = {}

local fighters = {}

Fighters.reviveEnabled = true
Fighters.flashRemote = nil
Fighters.toastRemote = nil

local function newStats()
	return {
		damageMul = 1,
		cooldownMul = 1,
		rangeBonus = 0,
		lifesteal = 0,
		spinMul = 1,
		slamMul = 1,
		slamRadius = 0,
		walkSpeed = Config.PlayerWalkSpeed,
		maxHp = Config.PlayerMaxHP,
		damageTakenMul = 1,
		dashCooldownMul = 1,
		rallyHeal = Config.Abilities.Rally.heal,
		rallyCooldownMul = 1,
		executeBonus = 0,
	}
end

local function getHumanoid(player)
	local character = player.Character
	if not character then
		return nil, nil
	end
	return character:FindFirstChildOfClass("Humanoid"), character
end

local function getRoot(player)
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart")
end

local function teleportToSpawn(player, offset)
	local character = player.Character
	if not character then
		return
	end
	if not character.PrimaryPart then
		character:PivotTo(CFrame.new(Config.PlayerSpawn))
		return
	end
	character:PivotTo(CFrame.new(Config.PlayerSpawn + Vector3.new(offset or 0, 0, 0)))
end

function Fighters.init(remotes)
	Fighters.flashRemote = remotes.Flash
	Fighters.toastRemote = remotes.Toast
end

function Fighters.get(player)
	return fighters[player]
end

function Fighters.tierFor(player)
	local f = fighters[player]
	if not f then
		return 1
	end
	if f.godly then
		return #Config.Swords
	end
	return f.tier
end

function Fighters.swordFor(player)
	return Config.swordForTier(Fighters.tierFor(player))
end

function Fighters.damageOf(player)
	local f = fighters[player]
	if not f then
		return 0
	end
	return math.floor(Fighters.swordFor(player).damage * f.stats.damageMul)
end

function Fighters.applyStats(player)
	local f = fighters[player]
	if not f then
		return
	end
	local humanoid = getHumanoid(player)
	if humanoid then
		humanoid.MaxHealth = f.stats.maxHp
		humanoid.Health = math.min(humanoid.Health, humanoid.MaxHealth)
		humanoid.WalkSpeed = f.stats.walkSpeed
		humanoid.JumpPower = Config.PlayerJumpPower
		humanoid.UseJumpPower = true
	end
end

function Fighters.onCharacter(player, character)
	local f = fighters[player]
	if not f then
		return
	end
	f.down = false
	f.downUntil = 0
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.MaxHealth = f.stats.maxHp
		humanoid.Health = f.stats.maxHp
		humanoid.WalkSpeed = f.stats.walkSpeed
		humanoid.JumpPower = Config.PlayerJumpPower
		humanoid.UseJumpPower = true
	end
	task.wait(0.15)
	if character.Parent then
		teleportToSpawn(player, math.random(-6, 6))
	end
	Swords.equip(character, Fighters.tierFor(player))
end

function Fighters.setup(player)
	if fighters[player] then
		return fighters[player]
	end
	local f = {
		stats = newStats(),
		tier = 1,
		godly = false,
		upgradeIds = {},
		nextSwing = 0,
		invulnUntil = 0,
		spinningUntil = 0,
		nextSpinTick = 0,
		down = false,
		downUntil = 0,
		cooldowns = { Dash = 0, Spin = 0, Slam = 0, Rally = 0 },
	}
	fighters[player] = f

	player.CharacterAdded:Connect(function(character)
		task.wait(0.1)
		Fighters.onCharacter(player, character)
	end)

	player.CharacterRemoving:Connect(function()
		local fighter = fighters[player]
		if fighter then
			fighter.nextSwing = 0
			fighter.spinningUntil = 0
			fighter.cooldowns = { Dash = 0, Spin = 0, Slam = 0, Rally = 0 }
		end
	end)

	task.spawn(function()
		local id = Config.GodlyGamePassID
		if id and id > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
			end)
			if ok and owns then
				f.godly = true
				if player.Character then
					Swords.equip(player.Character, Fighters.tierFor(player))
				end
			end
		elseif Config.GodlyFreeForTesting then
			f.godly = true
			if player.Character then
				Swords.equip(player.Character, Fighters.tierFor(player))
			end
		end
	end)

	if not player.Character then
		player:LoadCharacter()
	end
	return f
end

function Fighters.remove(player)
	fighters[player] = nil
end

function Fighters.setTier(player, tier)
	local f = fighters[player]
	if not f then
		return
	end
	f.tier = tier
	if player.Character then
		Swords.equip(player.Character, Fighters.tierFor(player))
	end
end

function Fighters.applyUpgrade(player, upgrade)
	local f = fighters[player]
	if not f or not upgrade then
		return
	end
	local oldMax = f.stats.maxHp
	upgrade.apply(f.stats)
	f.upgradeIds[#f.upgradeIds + 1] = upgrade.id

	local humanoid = getHumanoid(player)
	if f.stats.maxHp ~= oldMax and humanoid then
		humanoid.MaxHealth = f.stats.maxHp
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 25)
	end
	if humanoid then
		humanoid.WalkSpeed = f.stats.walkSpeed
	end
end

function Fighters.upgradeNames(player)
	local f = fighters[player]
	local names = {}
	if not f then
		return names
	end
	for _, id in ipairs(f.upgradeIds) do
		local upgrade = Upgrades.byId(id)
		if upgrade then
			names[#names + 1] = upgrade.name
		end
	end
	return names
end

function Fighters.damage(player, amount)
	local f = fighters[player]
	if not f then
		return
	end
	local humanoid = getHumanoid(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	if os.clock() < f.invulnUntil then
		return
	end
	humanoid.Health = humanoid.Health - amount * f.stats.damageTakenMul
	if Fighters.flashRemote then
		Fighters.flashRemote:FireClient(player)
	end
	if humanoid.Health <= 0 and not f.down then
		f.down = true
		f.downUntil = os.clock() + Config.ReviveTime
	end
end

function Fighters.heal(player, amount)
	local humanoid = getHumanoid(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
end

function Fighters.healAll(amount)
	for player in pairs(fighters) do
		Fighters.heal(player, amount)
	end
end

function Fighters.aliveCount()
	local count = 0
	for player in pairs(fighters) do
		local humanoid = getHumanoid(player)
		if humanoid and humanoid.Health > 0 then
			count = count + 1
		end
	end
	return count
end

local function spawnSlash(origin, look, range, color)
	local slash = Instance.new("Part")
	slash.Name = "Slash"
	slash.Anchored = true
	slash.CanCollide = false
	slash.CanQuery = false
	slash.CanTouch = false
	slash.Material = Enum.Material.Neon
	slash.Color = color
	slash.Transparency = 0.35
	slash.Size = Vector3.new(range * 1.2, 0.35, 1.6)
	slash.CFrame = CFrame.lookAt(origin + look * (range * 0.55), origin + look * (range * 0.55) + look)
		* CFrame.Angles(0, 0, math.rad(20))
	slash.Parent = workspace

	TweenService:Create(slash, TweenInfo.new(0.22), {
		Transparency = 1,
		Size = Vector3.new(range * 1.4, 0.35, 3.4),
	}):Play()

	task.delay(0.25, function()
		if slash.Parent then
			slash:Destroy()
		end
	end)
end

local function spawnBurst(position, color, radius)
	local burst = Instance.new("Part")
	burst.Anchored = true
	burst.CanCollide = false
	burst.CanQuery = false
	burst.CanTouch = false
	burst.Shape = Enum.PartType.Ball
	burst.Material = Enum.Material.Neon
	burst.Color = color
	burst.Transparency = 0.45
	burst.Size = Vector3.new(6, 6, 6)
	burst.Position = position
	burst.Parent = workspace

	TweenService:Create(burst, TweenInfo.new(0.35), {
		Size = Vector3.new(radius * 2, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()

	task.delay(0.4, function()
		if burst.Parent then
			burst:Destroy()
		end
	end)
end

function Fighters.swing(player, dir)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	if now < f.nextSwing then
		return
	end
	local humanoid, character = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end

	local sword = Fighters.swordFor(player)
	f.nextSwing = now + sword.cooldown * f.stats.cooldownMul
	Swords.swing(character, Config.SwingDuration)

	local look = root.CFrame.LookVector
	if dir and dir.Magnitude > 0.1 then
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.01 then
			look = flat.Unit
			root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
		end
	end
	local flatLook = Vector3.new(look.X, 0, look.Z).Unit
	local origin = root.Position

	spawnSlash(origin + Vector3.new(0, 1, 0), flatLook, sword.range + f.stats.rangeBonus, sword.glow)

	task.delay(Config.SwingHitDelay, function()
		if not character.Parent then
			return
		end
		local currentRoot = character:FindFirstChild("HumanoidRootPart")
		if not currentRoot then
			return
		end
		local range = sword.range + f.stats.rangeBonus
		local cosLimit = math.cos(math.rad(Config.SwingArcDegrees * 0.5))
		local flatRootLook = Vector3.new(currentRoot.CFrame.LookVector.X, 0, currentRoot.CFrame.LookVector.Z).Unit

		for _, enemy in ipairs(Enemies.list()) do
			if enemy.alive then
				local offset = enemy.part.Position - currentRoot.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local dist = flat.Magnitude
				if dist <= range + enemy.hitRadius then
					if dist < 0.5 or flat.Unit:Dot(flatRootLook) >= cosLimit then
						local amount = sword.damage * f.stats.damageMul
						if enemy.hp / enemy.maxHp <= 0.3 then
							amount = amount * (1 + f.stats.executeBonus)
						end
						Enemies.damage(enemy, amount, player)
					end
				end
			end
		end
	end)
end

function Fighters.dash(player, dir)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Dash or 0) > now then
		return
	end
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	local move = root.CFrame.LookVector
	if dir and dir.Magnitude > 0.1 then
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude > 0.01 then
			move = flat.Unit
		end
	end
	f.cooldowns.Dash = now + Config.Abilities.Dash.cooldown * f.stats.dashCooldownMul
	f.invulnUntil = now + Config.Abilities.Dash.invuln

	root.AssemblyLinearVelocity = Vector3.new(move.X, 0, move.Z) * Config.Abilities.Dash.power
		+ Vector3.new(0, 9, 0)
	spawnBurst(root.Position, Color3.fromRGB(120, 210, 255), 5)
end

function Fighters.spin(player)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Spin or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Spin = now + Config.Abilities.Spin.cooldown
	f.spinningUntil = now + Config.Abilities.Spin.duration
	f.nextSpinTick = now
	spawnBurst(getRoot(player).Position, Color3.fromRGB(200, 180, 255), Config.Abilities.Spin.radius)
end

function Fighters.slam(player)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Slam or 0) > now then
		return
	end
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Slam = now + Config.Abilities.Slam.cooldown

	root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X * 0.3, 46, root.AssemblyLinearVelocity.Z * 0.3)
	local radius = Config.Abilities.Slam.radius + f.stats.slamRadius

	task.delay(0.4, function()
		local currentRoot = getRoot(player)
		local currentHumanoid = getHumanoid(player)
		if not currentRoot or not currentHumanoid or currentHumanoid.Health <= 0 then
			return
		end
		local impact = Vector3.new(currentRoot.Position.X, 1.5, currentRoot.Position.Z)
		Enemies.damageInRadius(impact, radius, Config.Abilities.Slam.damage * f.stats.slamMul, player)
		spawnBurst(impact, Color3.fromRGB(255, 170, 80), radius)
	end)
end

function Fighters.rally(player)
	local f = fighters[player]
	if not f then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Rally or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Rally = now + Config.Abilities.Rally.cooldown * f.stats.rallyCooldownMul
	Fighters.heal(player, f.stats.rallyHeal)
	local root = getRoot(player)
	if root then
		spawnBurst(root.Position, Color3.fromRGB(140, 255, 160), 8)
	end
end

function Fighters.cooldowns(player)
	local f = fighters[player]
	local now = os.clock()
	local out = { Dash = 0, Spin = 0, Slam = 0, Rally = 0 }
	if not f then
		return out
	end
	for key, value in pairs(f.cooldowns) do
		out[key] = math.max(0, value - now)
	end
	return out
end

function Fighters.revive(player)
	local f = fighters[player]
	if not f then
		return
	end
	f.down = false
	f.downUntil = 0
	local humanoid = getHumanoid(player)
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = humanoid.MaxHealth
	else
		task.spawn(function()
			player:LoadCharacter()
		end)
	end
end

function Fighters.resetAll()
	for player, f in pairs(fighters) do
		f.stats = newStats()
		f.upgradeIds = {}
		f.tier = 1
		f.nextSwing = 0
		f.invulnUntil = 0
		f.spinningUntil = 0
		f.down = false
		f.downUntil = 0
		f.cooldowns = { Dash = 0, Spin = 0, Slam = 0, Rally = 0 }

		local humanoid, character = getHumanoid(player)
		if humanoid and character then
			humanoid.MaxHealth = f.stats.maxHp
			humanoid.Health = f.stats.maxHp
			humanoid.WalkSpeed = f.stats.walkSpeed
			teleportToSpawn(player, math.random(-6, 6))
			Swords.equip(character, Fighters.tierFor(player))
		else
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
	end
end

function Fighters.update(dt)
	local now = os.clock()
	for player, f in pairs(fighters) do
		if f.down and Fighters.reviveEnabled and now >= f.downUntil then
			f.down = false
			task.spawn(function()
				player:LoadCharacter()
			end)
		end

		if now < f.spinningUntil then
			if now >= f.nextSpinTick then
				f.nextSpinTick = now + Config.Abilities.Spin.tick
				local root = getRoot(player)
				local humanoid = getHumanoid(player)
				if root and humanoid and humanoid.Health > 0 then
					Enemies.damageInRadius(root.Position, Config.Abilities.Spin.radius, Config.Abilities.Spin.damage * f.stats.spinMul, player)
					local ring = Instance.new("Part")
					ring.Anchored = true
					ring.CanCollide = false
					ring.CanQuery = false
					ring.CanTouch = false
					ring.Shape = Enum.PartType.Ball
					ring.Material = Enum.Material.Neon
					ring.Color = Color3.fromRGB(215, 195, 255)
					ring.Transparency = 0.65
					ring.Size = Vector3.new(3, 3, 3)
					ring.Position = Vector3.new(root.Position.X, 2, root.Position.Z)
					ring.Parent = workspace
					TweenService:Create(ring, TweenInfo.new(0.2), {
						Size = Vector3.new(Config.Abilities.Spin.radius * 2, 3, Config.Abilities.Spin.radius * 2),
						Transparency = 1,
					}):Play()
					task.delay(0.25, function()
						if ring.Parent then
							ring:Destroy()
						end
					end)
				end
			end
		end
	end
end

return Fighters

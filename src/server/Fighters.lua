-- One "fighter" per player: stats, sword, swing, dash, spin, slam, rally.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"))
local Classes = require(ReplicatedStorage:WaitForChild("Classes"))
local Servants = require(script.Parent.Servants)
local Swords = require(script.Parent.Swords)
local Enemies = require(script.Parent.Enemies)
local Shots = require(script.Parent.Shots)

local Fighters = {}

local fighters = {}
-- character -> procedural rig state (see the animation block further down)
local playerRigs = {}
-- Forward declaration: grantGodly (below) needs this, but the body lives further
-- down next to setClass where the stats are worked out.
local maxHpFor
local spinEffects = {}
-- Declared up front: revive() below clears the effect, which is defined further down.
local destroySpinEffect

Fighters.reviveEnabled = true
Fighters.onDeath = nil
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
		critChance = 0,
		critMultiplier = 1,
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

-- Game.server flips this while the lobby phase is running, so a fresh character
-- lands in the waiting hall instead of inside the dungeon.
Fighters.lobbyMode = true

local function teleportToSpawn(player, offset)	local character = player.Character
	if not character then
		return
	end
	local base = Fighters.lobbyMode and Config.LobbySpawn or Config.PlayerSpawn
	if not character.PrimaryPart then
		character:PivotTo(CFrame.new(base))
		return
	end
	character:PivotTo(CFrame.new(base + Vector3.new(offset or 0, 0, 0)))
end

-- Which cosmetic skin to use for whatever the player is actually holding.
local CLASS_WEAPON = { Archer = "bow", Mage = "staff", Soldier = "rifle", Necromancer = "scythe" }
local function currentSkin(f)
	local weaponId = CLASS_WEAPON[f.classId]
	if not weaponId then
		weaponId = Config.swordForTier(f.tier or 1).id
	end
	return f.skinChoices and f.skinChoices[weaponId] or nil
end

local function refreshWeapon(player)
	local f = fighters[player]
	local character = player.Character
	if not f or not character then
		return
	end
	if f.classId == "Archer" then
		Swords.equipBow(character, currentSkin(f), Fighters.tierFor(player))
	elseif f.classId == "Mage" then
		Swords.equipStaff(character, currentSkin(f))
	elseif f.classId == "Paladin" then
		Swords.equipGreatsword(character, Fighters.tierFor(player), currentSkin(f))
	elseif f.classId == "Soldier" then
		Swords.equipRifle(character, currentSkin(f))
	elseif f.classId == "Necromancer" then
		Swords.equipNecroRobes(character)
		Swords.equipScythe(character, currentSkin(f), Fighters.tierFor(player))
	elseif f.classId == "Angelic" then
		Swords.equipAngelicArmor(character)
		Swords.equipAngelicGreatsword(character, Fighters.tierFor(player), currentSkin(f))
	else
		Swords.equip(character, Fighters.tierFor(player), currentSkin(f))
	end
end

function Fighters.refresh(player)
	refreshWeapon(player)
end

function Fighters.init(remotes)
	Fighters.flashRemote = remotes.Flash
	Fighters.toastRemote = remotes.Toast
	Fighters.sfxRemote = remotes.Sfx

	-- combo hooks: enemies ask us for the damage multiplier, then report the hit back
	Enemies.applyCombo = function(killer, amount)
		local f = fighters[killer]
		if not f then
			return amount
		end
		if (f.hitCombo or 0) >= 20 and os.clock() < (f.hitComboExpire or 0) then
			amount = amount * 1.5
		end
		if f.doubleDamage then
			amount = amount * 2
		end
		return amount
	end

	Enemies.registerCombo = function(killer)
		local f = fighters[killer]
		if not f then
			return
		end
		local now = os.clock()
		if now > (f.hitComboExpire or 0) then
			f.hitCombo = 0
		end
		f.hitCombo = math.min((f.hitCombo or 0) + 1, 20)
		f.hitComboExpire = now + 3
	end
end

function Fighters.combo(player)
	local f = fighters[player]
	if not f or os.clock() > (f.hitComboExpire or 0) then
		return 0
	end
	return f.hitCombo or 0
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
	f.boostUntil = nil
	f.comboStep = 0
	f.comboExpire = 0
	f.hitCombo = 0
	f.hitComboExpire = 0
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
	refreshWeapon(player)
	task.delay(0.9, function()
		if character.Parent then
			Swords.realign(character)
		end
	end)
	if spinEffects[player] then
		destroySpinEffect(spinEffects[player])
		spinEffects[player] = nil
	end
end

function Fighters.setup(player)
	if fighters[player] then
		return fighters[player]
	end
	local f = {
		stats = newStats(),
		tier = 1,
		godly = false,
		doubleCoins = false,
		doubleDamage = false,
		ammo = Config.SoldierMagSize,
		magSize = Config.SoldierMagSize,
		reloadTime = Config.SoldierReloadTime,
		classId = "Knight",
		classDamageMul = 1,
		classCooldownMul = 1,
		upgradeIds = {},
		nextSwing = 0,
		berserkUntil = 0,
		scrap = 0,
		noAttackUntil = 0,
		killCount = 0,
		doubleJumpReady = true,
		hitCombo = 0,
		hitComboExpire = 0,
		aggro = {},
		invulnUntil = 0,
		spinningUntil = 0,
		nextSpinTick = 0,
		down = false,
		downUntil = 0,
		cooldowns = { Dash = 0, Spin = 0, Slam = 0, Rally = 0, Hunter = 0, Rain = 0, Berserk = 0, Nova = 0, Meteor = 0, Chain = 0, Rush = 0, Consecrate = 0, Aegis = 0, Grenade = 0, Reinforce = 0, Airstrike = 0, Scythe = 0, Harvest = 0, Army = 0, Judgement = 0, Ascend = 0, Realm = 0 },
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
			fighter.cooldowns = { Dash = 0, Spin = 0, Slam = 0, Rally = 0, Hunter = 0, Rain = 0, Berserk = 0, Nova = 0, Meteor = 0, Chain = 0, Rush = 0, Consecrate = 0, Aegis = 0, Grenade = 0, Reinforce = 0, Airstrike = 0, Scythe = 0, Harvest = 0, Army = 0, Judgement = 0, Ascend = 0, Realm = 0 }
			fighter.ammo = fighter.magSize or Config.SoldierMagSize
			fighter.reloadEnds = nil
		end
	end)

	task.spawn(function()
		-- one ownership check per pass: a real pass id asks Roblox, 0 falls back to the testing flag
		local function owns(passId, freeForTesting)
			if passId and passId > 0 then
				local ok, result = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
				end)
				return ok and result == true
			end
			return freeForTesting == true
		end

		if owns(Config.GodlyGamePassID, Config.GodlyFreeForTesting) then
			Fighters.grantGodly(player)
		end
		if owns(Config.CoinPassID, Config.CoinPassFreeForTesting) then
			Fighters.grantCoinPass(player)
		end
		if owns(Config.DamagePassID, Config.DamagePassFreeForTesting) then
			Fighters.grantDamagePass(player)
		end
	end)

	if not player.Character then
		player:LoadCharacter()
	else
		task.spawn(function()
			Fighters.onCharacter(player, player.Character)
		end)
	end
	return f
end

function Fighters.remove(player)
	fighters[player] = nil
end

-- Called when the Godly game pass is owned (on join, or straight after a purchase).
function Fighters.grantGodly(player)
	local f = fighters[player]
	if not f or f.godly then
		return false
	end
	f.godly = true
	f.stats.maxHp = maxHpFor(f, Classes.get(f.classId or "Knight"))

	if player.Character then
		refreshWeapon(player)
		local humanoid = getHumanoid(player)
		if humanoid then
			humanoid.MaxHealth = f.stats.maxHp
			humanoid.Health = humanoid.MaxHealth
		end
	end
	return true
end

-- 2x Money: doubles monster coins on every kill and doubled coins at the end of a run.
function Fighters.grantCoinPass(player)
	local f = fighters[player]
	if not f or f.doubleCoins then
		return false
	end
	f.doubleCoins = true
	return true
end

-- 2x Damage: applied inside Enemies.applyCombo, so it covers every damage source.
function Fighters.grantDamagePass(player)
	local f = fighters[player]
	if not f or f.doubleDamage then
		return false
	end
	f.doubleDamage = true
	return true
end

maxHpFor = function(f, classDef)
	local classBonus = classDef and (classDef.hpBonus or 0) or 0
	local bundleBonus = f.godly and (Config.GodlyBonusHP or 0) or 0
	local rule = Config.ActiveRule
	local ruleMul = (rule and rule.playerHp) or 1
	return math.floor((Config.PlayerMaxHP + classBonus + bundleBonus) * ruleMul)
end

function Fighters.setClass(player, classDef)
	local f = fighters[player]
	if not f or not classDef then
		return
	end
	f.classId = classDef.id
	f.classDamageMul = classDef.damageMul or 1
	f.classCooldownMul = 1 / (classDef.swingMul or 1)
	f.stats.maxHp = maxHpFor(f, classDef)
	f.stats.walkSpeed = (classDef.speed or Config.PlayerWalkSpeed) * ((Config.ActiveRule and Config.ActiveRule.playerSpeed) or 1)
	f.ammo = Config.SoldierMagSize
	f.magSize = Config.SoldierMagSize
	f.reloadEnds = nil
	refreshWeapon(player)

	local humanoid = getHumanoid(player)
	if humanoid then
		humanoid.MaxHealth = f.stats.maxHp
		humanoid.Health = math.min(humanoid.Health, humanoid.MaxHealth)
		humanoid.WalkSpeed = f.stats.walkSpeed
	end
end

function Fighters.addScrap(player, amount)
	local f = fighters[player]
	if not f then
		return 0
	end
	if f.doubleCoins then
		amount = amount * 2
	end
	f.scrap = math.max(0, (f.scrap or 0) + amount)
	return f.scrap
end

function Fighters.setCrouch(player, on)
	local f = fighters[player]
	if not f or f.crouched == on then
		return
	end
	f.crouched = on

	local humanoid = getHumanoid(player)
	if not humanoid then
		return
	end
	local crouch = Config.Crouch or {}
	local base = f.stats.walkSpeed or Config.PlayerWalkSpeed
	humanoid.WalkSpeed = on and math.max(6, base * (crouch.speedMul or 0.45)) or base
	if on then
		-- remember the rig's own hip height rather than assuming R15's value
		f.baseHipHeight = f.baseHipHeight or humanoid.HipHeight
		humanoid.HipHeight = f.baseHipHeight - (crouch.hipDrop or 0.55)
	else
		humanoid.HipHeight = f.baseHipHeight or humanoid.HipHeight
	end
	humanoid.CameraOffset = on and Vector3.new(0, -(crouch.cameraDrop or 0.8), 0) or Vector3.new(0, 0, 0)
end

function Fighters.isCrouched(player)
	local f = fighters[player]
	return f ~= nil and f.crouched == true
end

function Fighters.setTier(player, tier)	local f = fighters[player]
	if not f then
		return
	end
	f.tier = tier
	if player.Character then
		Swords.equip(player.Character, Fighters.tierFor(player), currentSkin(f))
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
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + 250)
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

function Fighters.damage(player, amount, source)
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

	local applied = amount * f.stats.damageTakenMul
	humanoid.Health = humanoid.Health - applied

	if source then
		f.aggro = f.aggro or {}
		f.aggro[source] = (f.aggro[source] or 0) + applied
		-- the golem's fists are heavy: a hit leaves you slow for a moment
		if source.kind == "IceGolem" then
			f.slowUntil = os.clock() + 1.4
			humanoid.WalkSpeed = math.max(6, f.stats.walkSpeed * 0.5)
		end
	end

	if Fighters.flashRemote then
		Fighters.flashRemote:FireClient(player)
	end
	if humanoid.Health <= 0 and not f.down then
		f.down = true
		f.downUntil = os.clock() + Config.ReviveTime
		if Fighters.onDeath then
			Fighters.onDeath(player)
		end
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

local function spawnSlash(origin, look, range, color, vertical)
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
	local slashCF = CFrame.lookAt(origin + look * (range * 0.55), origin + look * (range * 0.55) + look)
		* CFrame.Angles(0, 0, math.rad(20))
	if vertical then
		slashCF = slashCF * CFrame.Angles(0, 0, math.rad(90))
	end
	slash.CFrame = slashCF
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

local function spawnBurst(position, color, radius)	local burst = Instance.new("Part")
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

	-- start the arm animation that matches the sword swing
	local rig = playerRigs[character]
	if rig then
		rig.attackDuration = Config.SwingDuration or 0.22
		rig.attackUntil = os.clock() + rig.attackDuration
	end

	local sword = Fighters.swordFor(player)
	f.nextSwing = now + sword.cooldown * f.stats.cooldownMul * (f.classCooldownMul or 1)

	-- three-hit combo: left slash, right slash, overhead chop
	if now > (f.comboExpire or 0) then
		f.comboStep = 0
	end
	f.comboStep = ((f.comboStep or 0) % 3) + 1
	f.comboExpire = now + 1.2

	local style = "left"
	local damageMul = 1
	local arcDegrees = Config.SwingArcDegrees
	local hitDelay = Config.SwingHitDelay
	if f.comboStep == 2 then
		style = "right"
	elseif f.comboStep == 3 then
		style = "overhead"
		damageMul = 1.6
		arcDegrees = 150
		hitDelay = 0.14
	end

	Swords.swing(character, Config.SwingDuration, style)

	-- a sword swing is loud: anything that hunts by sound hears it from far away
	if Enemies.emitNoise then
		Enemies.emitNoise(root.Position, 2.4)
	end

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
	local slashColor = sword.glow
	if style == "overhead" then
		slashColor = sword.glow:Lerp(Color3.new(1, 1, 1), 0.35)
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + flatLook * 10
	end

	spawnSlash(origin + Vector3.new(0, 1, 0), flatLook, sword.range + f.stats.rangeBonus, slashColor, style == "overhead")

	task.delay(hitDelay, function()
		if not character.Parent then
			return
		end
		local currentRoot = character:FindFirstChild("HumanoidRootPart")
		if not currentRoot then
			return
		end
		local range = sword.range + f.stats.rangeBonus
		local cosLimit = math.cos(math.rad(arcDegrees * 0.5))
		local flatRootLook = Vector3.new(currentRoot.CFrame.LookVector.X, 0, currentRoot.CFrame.LookVector.Z).Unit

		for _, enemy in ipairs(Enemies.list()) do
			if enemy.alive then
				local offset = enemy.part.Position - currentRoot.Position
				local flat = Vector3.new(offset.X, 0, offset.Z)
				local dist = flat.Magnitude
				if dist <= range + enemy.hitRadius then
					if dist < 0.5 or flat.Unit:Dot(flatRootLook) >= cosLimit then
						local amount = sword.damage * f.stats.damageMul * (f.classDamageMul or 1) * damageMul
						if enemy.hp / enemy.maxHp <= 0.3 then
							amount = amount * (1 + f.stats.executeBonus)
						end
						local combat = Config.Combat or {}
						local crit = math.random() < ((combat.critChance or 0.12) + (f.stats.critChance or 0))
						if crit then
							amount = amount * (((f.stats.critMultiplier or 1) * (combat.critMultiplier or 1.8)))
						end
						Enemies.damage(enemy, amount, player, crit)
					end
				end
			end
		end
	end)
end

-- ------------------------------ archer kit ------------------------------
function Fighters.shoot(player, dir, charge)
	local f = fighters[player]
	if not f or f.classId ~= "Archer" then
		return
	end
	local now = os.clock()
	if now < f.nextSwing then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end

	local power = math.clamp(charge or 0, 0, 1)
	local sword = Fighters.swordFor(player)
	local rate = 0.62 * f.stats.cooldownMul * f.classCooldownMul
	if f.berserkUntil and now < f.berserkUntil then
		rate = rate / 1.4
	end
	f.nextSwing = now + rate

	local aim = root.CFrame.LookVector
	if dir and dir.Magnitude > 0.1 then
		aim = dir.Unit
	end
	local character = player.Character
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(aim.X, 0, aim.Z))

	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * (0.55 + power * 0.9)
	Shots.spawn(player, root.Position + aim * 2 + Vector3.new(0, 1.2, 0), aim, {
		speed = 95 + power * 35,
		damage = damage,
		radius = 1.1 + power * 0.5,
		color = Color3.fromRGB(255, 236, 150),
	})
	if character then
		Swords.bowRecoil(character)
	end
end

function Fighters.hunterShot(player, dir)
	local f = fighters[player]
	if not f or f.classId ~= "Archer" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Hunter or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Hunter = now + 8

	local aim = root.CFrame.LookVector
	if dir and dir.Magnitude > 0.1 then
		aim = dir.Unit
	end
	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 1.35 * 1.5
	Shots.spawn(player, root.Position + aim * 2 + Vector3.new(0, 1.2, 0), aim, {
		speed = 130,
		damage = damage,
		radius = 2.2,
		color = Color3.fromRGB(255, 200, 40),
		life = 2.6,
	})
	local character = player.Character
	if character then
		Swords.bowRecoil(character)
	end
	spawnBurst(root.Position, Color3.fromRGB(255, 200, 40), 3)
end

function Fighters.berserk(player)
	local f = fighters[player]
	if not f or f.classId ~= "Archer" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Berserk or 0) > now then
		return
	end
	f.cooldowns.Berserk = now + 26
	f.berserkUntil = now + 10
	local root = getRoot(player)
	if root then
		spawnBurst(root.Position, Color3.fromRGB(255, 110, 110), 7)
	end
	if Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "BERSERK!  +40% fire rate for 10s")
	end
end

function Fighters.arrowRain(player)
	local f = fighters[player]
	if not f or f.classId ~= "Archer" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Rain or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Rain = now + 18

	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 0.8
	local count = 10 + math.random(0, 10)
	Shots.spawnRain(player, root.Position, 20, count, damage)
	if Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "ARROW RAIN - " .. count .. " arrows")
	end
end

-- ------------------------------- mage kit -------------------------------
local function spawnBeam(fromPos, toPos, color)
	local delta = toPos - fromPos
	local length = delta.Magnitude
	if length < 0.1 then
		return
	end
	local beam = Instance.new("Part")
	beam.Name = "Bolt"
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Transparency = 0.15
	beam.Size = Vector3.new(0.35, 0.35, length)
	beam.CFrame = CFrame.lookAt(fromPos, toPos) * CFrame.new(0, 0, -length / 2)
	beam.Parent = workspace

	TweenService:Create(beam, TweenInfo.new(0.2), { Transparency = 1 }):Play()
	task.delay(0.25, function()
		if beam.Parent then
			beam:Destroy()
		end
	end)
end

function Fighters.cast(player, dir, charge)
	local f = fighters[player]
	if not f or f.classId ~= "Mage" then
		return
	end
	local now = os.clock()
	if now < f.nextSwing then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end

	local power = math.clamp(charge or 0, 0, 1)
	local sword = Fighters.swordFor(player)
	f.nextSwing = now + 0.85 * f.stats.cooldownMul * f.classCooldownMul

	local aim = root.CFrame.LookVector
	if dir and dir.Magnitude > 0.1 then
		aim = dir.Unit
	end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(aim.X, 0, aim.Z))

	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * (0.8 + power * 1.1)
	Shots.spawn(player, root.Position + aim * 2 + Vector3.new(0, 1.4, 0), aim, {
		speed = 52 + power * 18,
		damage = damage,
		radius = 1.6 + power * 0.8,
		splash = 5 + power * 4,
		size = Vector3.new(1.6 + power, 1.6 + power, 1.6 + power),
		color = Color3.fromRGB(150, 170, 255),
		life = 2.6,
	})
end

function Fighters.frostNova(player)
	local f = fighters[player]
	if not f or f.classId ~= "Mage" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Nova or 0) > now then
		return
	end
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Nova = now + 10

	local radius = 13
	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 1.2
	Enemies.damageInRadius(root.Position, radius, damage, player)
	Enemies.applySlow(root.Position, radius, 0.4, 3)

	local ring = Instance.new("Part")
	ring.Name = "FrostRing"
	ring.Shape = Enum.PartType.Ball
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(150, 240, 255)
	ring.Transparency = 0.45
	ring.Size = Vector3.new(4, 1.2, 4)
	ring.Position = Vector3.new(root.Position.X, 2, root.Position.Z)
	ring.Parent = workspace

	TweenService:Create(ring, TweenInfo.new(0.35), {
		Size = Vector3.new(radius * 2, 1.2, radius * 2),
		Transparency = 1,
	}):Play()
	task.delay(0.4, function()
		if ring.Parent then
			ring:Destroy()
		end
	end)
end

function Fighters.meteor(player, dir)
	local f = fighters[player]
	if not f or f.classId ~= "Mage" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Meteor or 0) > now then
		return
	end
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Meteor = now + 20

	local aim = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if dir and dir.Magnitude > 0.1 then
		aim = Vector3.new(dir.X, 0, dir.Z)
	end
	if aim.Magnitude < 0.01 then
		aim = Vector3.new(0, 0, 1)
	end
	aim = aim.Unit

	local target = Vector3.new(root.Position.X, 1.5, root.Position.Z) + aim * 26
	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 3
	Shots.spawnMeteor(player, target, 1, 16, damage)
end

function Fighters.chainLightning(player)
	local f = fighters[player]
	if not f or f.classId ~= "Mage" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Chain or 0) > now then
		return
	end
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Chain = now + 16

	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 2

	local from = root.Position + Vector3.new(0, 1, 0)
	local used = {}
	for jump = 1, 5 do
		local limit = (jump == 1) and 34 or 20
		local best = nil
		local bestDist = limit
		for _, enemy in ipairs(Enemies.list()) do
			if enemy.alive and not used[enemy] then
				local d = (enemy.part.Position - from).Magnitude
				if d < bestDist then
					best = enemy
					bestDist = d
				end
			end
		end
		if not best then
			break
		end
		used[best] = true
		spawnBeam(from, best.part.Position, Color3.fromRGB(190, 215, 255))
		Enemies.damage(best, damage, player)
		damage = damage * 0.85
		from = best.part.Position
	end
end

-- ------------------------------ paladin kit ------------------------------
function Fighters.rapidStrikes(player)
	local f = fighters[player]
	if not f or f.classId ~= "Paladin" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Rush or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Rush = now + 12

	local damage = 80 * f.stats.damageMul * f.classDamageMul
	local radius = 10

	task.spawn(function()
		for i = 1, 7 do
			local character = player.Character
			local currentRoot = getRoot(player)
			local currentHumanoid = getHumanoid(player)
			if not character or not currentRoot or not currentHumanoid or currentHumanoid.Health <= 0 then
				break
			end

			Swords.swing(character, 0.24, (i % 2 == 0) and "right" or "left")
			Enemies.damageInRadius(currentRoot.Position, radius, damage, player)
			spawnBurst(currentRoot.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 225, 160), 5)
			task.wait(3 / 7)
		end
	end)
end

function Fighters.consecrate(player)
	local f = fighters[player]
	if not f or f.classId ~= "Paladin" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Consecrate or 0) > now then
		return
	end
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Consecrate = now + 14

	local radius = 11
	local center = Vector3.new(root.Position.X, 1.2, root.Position.Z)

	local field = Instance.new("Part")
	field.Name = "Consecration"
	field.Shape = Enum.PartType.Ball
	field.Anchored = true
	field.CanCollide = false
	field.CanQuery = false
	field.CanTouch = false
	field.Material = Enum.Material.Neon
	field.Color = Color3.fromRGB(255, 235, 170)
	field.Transparency = 0.6
	field.Size = Vector3.new(4, 0.8, 4)
	field.Position = center
	field.Parent = workspace
	TweenService:Create(field, TweenInfo.new(0.4), {
		Size = Vector3.new(radius * 2, 0.8, radius * 2),
	}):Play()

	local tickDamage = 25 * f.stats.damageMul * f.classDamageMul
	for i = 1, 8 do
		task.delay((i - 1) * 0.5, function()
			if field.Parent then
				Enemies.damageInRadius(center, radius, tickDamage, player)
				Fighters.heal(player, 15)
			end
		end)
	end

	task.delay(4, function()
		if field.Parent then
			field:Destroy()
		end
	end)
end

function Fighters.aegis(player)
	local f = fighters[player]
	if not f or f.classId ~= "Paladin" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Aegis or 0) > now then
		return
	end
	local root = getRoot(player)
	local humanoid = getHumanoid(player)
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	f.cooldowns.Aegis = now + 30
	f.invulnUntil = now + 4

	Fighters.heal(player, math.floor(humanoid.MaxHealth * 0.3))

	local bubble = Instance.new("Part")
	bubble.Name = "Aegis"
	bubble.Shape = Enum.PartType.Ball
	bubble.Anchored = true
	bubble.CanCollide = false
	bubble.CanQuery = false
	bubble.CanTouch = false
	bubble.Material = Enum.Material.Neon
	bubble.Color = Color3.fromRGB(255, 235, 170)
	bubble.Transparency = 0.55
	bubble.Size = Vector3.new(8, 8, 8)
	bubble.Position = root.Position
	bubble.Parent = workspace

	TweenService:Create(bubble, TweenInfo.new(0.3), {
		Size = Vector3.new(12, 12, 12),
	}):Play()
	task.delay(4, function()
		if bubble.Parent then
			bubble:Destroy()
		end
	end)

	if Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "AEGIS - 4s of immunity")
	end
end

-- ------------------------------ soldier kit ------------------------------
function Fighters.reload(player)
	local f = fighters[player]
	if not f or f.classId ~= "Soldier" then
		return false
	end
	if f.reloadEnds then
		return false
	end
	if (f.ammo or 0) >= (f.magSize or 0) then
		return false
	end
	f.reloadEnds = os.clock() + (f.reloadTime or 1.7)
	if Fighters.sfxRemote then
		Fighters.sfxRemote:FireClient(player, "reload")
	end
	return true
end

function Fighters.rifle(player, dir)
	local f = fighters[player]
	if not f or f.classId ~= "Soldier" then
		return
	end
	local now = os.clock()
	if now < f.nextSwing - 0.02 or f.reloadEnds then
		return
	end
	if (f.ammo or 0) <= 0 then
		Fighters.reload(player)
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.nextSwing = now + 0.16
	f.ammo = math.max(0, (f.ammo or 0) - 1)

	local aim = root.CFrame.LookVector
	if dir and dir.Magnitude > 0.1 then
		aim = dir.Unit
	end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(aim.X, 0, aim.Z))

	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 0.5
	Shots.spawn(player, root.Position + aim * 2 + Vector3.new(0, 1.3, 0), aim, {
		speed = 220,
		damage = damage,
		radius = 0.9,
		color = Color3.fromRGB(255, 240, 180),
		life = 1.2,
		size = Vector3.new(0.14, 0.14, 2.2),
	})
end

function Fighters.grenade(player, dir)
	local f = fighters[player]
	if not f or f.classId ~= "Soldier" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Grenade or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Grenade = now + 10

	local aim = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if dir and dir.Magnitude > 0.1 then
		aim = Vector3.new(dir.X, 0, dir.Z)
	end
	if aim.Magnitude < 0.01 then
		aim = Vector3.new(0, 0, 1)
	end
	aim = aim.Unit

	local target = Vector3.new(root.Position.X, 1.2, root.Position.Z) + aim * 14
	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 2

	local grenade = Instance.new("Part")
	grenade.Shape = Enum.PartType.Ball
	grenade.Size = Vector3.new(0.7, 0.7, 0.7)
	grenade.Color = Color3.fromRGB(60, 74, 50)
	grenade.Material = Enum.Material.Metal
	grenade.Anchored = true
	grenade.CanCollide = false
	grenade.CanQuery = false
	grenade.CanTouch = false
	grenade.Position = root.Position + aim * 2 + Vector3.new(0, 1.5, 0)
	grenade.Parent = workspace

	TweenService:Create(grenade, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = target + Vector3.new(0, 1, 0),
	}):Play()

	task.delay(2.2, function()
		if grenade.Parent then
			grenade:Destroy()
		end
		Enemies.damageInRadius(target, 6, damage, player)
		local burst = Instance.new("Part")
		burst.Shape = Enum.PartType.Ball
		burst.Anchored = true
		burst.CanCollide = false
		burst.CanQuery = false
		burst.CanTouch = false
		burst.Material = Enum.Material.Neon
		burst.Color = Color3.fromRGB(255, 170, 90)
		burst.Transparency = 0.25
		burst.Size = Vector3.new(4, 4, 4)
		burst.Position = target
		burst.Parent = workspace
		TweenService:Create(burst, TweenInfo.new(0.3), {
			Size = Vector3.new(14, 14, 14),
			Transparency = 1,
		}):Play()
		task.delay(0.35, function()
			if burst.Parent then
				burst:Destroy()
			end
		end)
	end)
end

function Fighters.reinforce(player)
	local f = fighters[player]
	if not f or f.classId ~= "Soldier" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Reinforce or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Reinforce = now + 30
	f.noAttackUntil = now + 4

	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 0.7
	for i = 1, 2 do
		local angle = (i / 2) * math.pi * 2
		Servants.spawn(player, root.Position + Vector3.new(math.cos(angle) * 6, 0, math.sin(angle) * 6), damage, 4, "soldier")
	end

	if Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "REINFORCEMENTS INBOUND - your gun is down for 4s")
	end
end

function Fighters.airstrike(player, dir)
	local f = fighters[player]
	if not f or f.classId ~= "Soldier" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Airstrike or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Airstrike = now + 40

	local aim = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if dir and dir.Magnitude > 0.1 then
		aim = Vector3.new(dir.X, 0, dir.Z)
	end
	if aim.Magnitude < 0.01 then
		aim = Vector3.new(0, 0, 1)
	end
	aim = aim.Unit

	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 3
	local base = Vector3.new(root.Position.X, 1.5, root.Position.Z)

	for i = 1, 5 do
		local point = base + aim * (10 + i * 5)
		Shots.spawnMeteor(player, point, 2 + i * 0.12, 9, damage)
	end

	if Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "AIRSTRIKE INBOUND")
	end
end

-- ----------------------------- necromancer kit -----------------------------
function Fighters.scytheDash(player, dir)
	local f = fighters[player]
	if not f or f.classId ~= "Necromancer" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Scythe or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Scythe = now + 9

	local aim = root.CFrame.LookVector
	if dir and dir.Magnitude > 0.1 then
		aim = dir.Unit
	end
	aim = Vector3.new(aim.X, 0, aim.Z)
	if aim.Magnitude < 0.01 then
		aim = Vector3.new(0, 0, 1)
	end
	aim = aim.Unit

	root.CFrame = CFrame.lookAt(root.Position, root.Position + aim)
	f.invulnUntil = now + 0.35

	local hit = {}
	task.spawn(function()
		for step = 1, 7 do
			local character = player.Character
			local currentRoot = getRoot(player)
			local currentHumanoid = getHumanoid(player)
			if not character or not currentRoot or not currentHumanoid or currentHumanoid.Health <= 0 then
				break
			end

			currentRoot.AssemblyLinearVelocity = aim * 72 + Vector3.new(0, 7, 0)
			local position = currentRoot.Position

			for _, enemy in ipairs(Enemies.list()) do
				if enemy.alive and not hit[enemy] then
					local offset = enemy.part.Position - position
					local flat = Vector3.new(offset.X, 0, offset.Z)
					if flat.Magnitude <= 5 + enemy.hitRadius then
						hit[enemy] = true
						Enemies.damage(enemy, 30, player)
					end
				end
			end

			if step % 2 == 0 then
				spawnBurst(position, Color3.fromRGB(170, 255, 200), 4)
			end
			task.wait(0.05)
		end
	end)
end

function Fighters.harvest(player)
	local f = fighters[player]
	if not f or f.classId ~= "Necromancer" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Harvest or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Harvest = now + 12

	local radius = 13
	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 1.6
	local hits = 0

	for _, enemy in ipairs(Enemies.list()) do
		if enemy.alive then
			local offset = enemy.part.Position - root.Position
			local flat = Vector3.new(offset.X, 0, offset.Z)
			if flat.Magnitude <= radius + enemy.hitRadius then
				Enemies.damage(enemy, damage, player)
				hits = hits + 1
			end
		end
	end

	if hits > 0 then
		Fighters.heal(player, 25 * math.min(hits, 5))
	end

	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(140, 255, 200)
	ring.Transparency = 0.45
	ring.Size = Vector3.new(4, 1.2, 4)
	ring.Position = Vector3.new(root.Position.X, 2, root.Position.Z)
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.35), {
		Size = Vector3.new(radius * 2, 1.2, radius * 2),
		Transparency = 1,
	}):Play()
	task.delay(0.4, function()
		if ring.Parent then
			ring:Destroy()
		end
	end)
end

function Fighters.army(player)
	local f = fighters[player]
	if not f or f.classId ~= "Necromancer" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Army or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Army = now + 35

	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 0.8
	for i = 1, 3 do
		local angle = (i / 3) * math.pi * 2
		Servants.spawn(player, root.Position + Vector3.new(math.cos(angle) * 6, 0, math.sin(angle) * 6), damage, 12, "bone")
	end

	if Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "ARMY OF THE DEAD")
	end
end

-- ---------------------------- angelic kit ----------------------------
function Fighters.divineJudgement(player)
	local f = fighters[player]
	if not f or f.classId ~= "Angelic" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Judgement or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Judgement = now + 14

	local radius = 16
	local threatLine = humanoid.MaxHealth * 0.25
	local executed = 0

	for _, enemy in ipairs(Enemies.list()) do
		if enemy.alive then
			local offset = enemy.part.Position - root.Position
			local flat = Vector3.new(offset.X, 0, offset.Z)
			if flat.Magnitude <= radius + enemy.hitRadius then
				local lowHealth = (enemy.hp / enemy.maxHp) < 0.3
				local threat = ((f.aggro and f.aggro[enemy]) or 0) >= threatLine
				if lowHealth or threat then
					Enemies.damage(enemy, enemy.hp + 1, player)
					executed = executed + 1
				end
			end
		end
	end

	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Ball
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 245, 200)
	ring.Transparency = 0.35
	ring.Size = Vector3.new(4, 1.2, 4)
	ring.Position = Vector3.new(root.Position.X, 2, root.Position.Z)
	ring.Parent = workspace
	TweenService:Create(ring, TweenInfo.new(0.4), {
		Size = Vector3.new(radius * 2, 1.2, radius * 2),
		Transparency = 1,
	}):Play()
	task.delay(0.45, function()
		if ring.Parent then
			ring:Destroy()
		end
	end)

	if executed > 0 and Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "DIVINE JUDGEMENT - " .. executed .. " executed")
	end
end

function Fighters.divineRealm(player)
	local f = fighters[player]
	if not f or f.classId ~= "Angelic" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Realm or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Realm = now + 50

	local duration = 12
	local center = Vector3.new(root.Position.X, 0, root.Position.Z)
	Enemies.freezeAll(duration)

	-- white and gold pillars around the arena
	local pillarFolder = Instance.new("Folder")
	pillarFolder.Name = "DivineRealm"
	pillarFolder.Parent = workspace

	for i = 1, 10 do
		local angle = (i / 10) * math.pi * 2
		local position = center + Vector3.new(math.cos(angle) * 22, 0, math.sin(angle) * 22)

		local pillar = Instance.new("Part")
		pillar.Anchored = true
		pillar.CanCollide = false
		pillar.CanQuery = false
		pillar.CanTouch = false
		pillar.Material = Enum.Material.Marble
		pillar.Color = Color3.fromRGB(248, 246, 238)
		pillar.Size = Vector3.new(3, 16, 3)
		pillar.CFrame = CFrame.new(position + Vector3.new(0, 8, 0))
		pillar.Transparency = 1
		pillar.Parent = pillarFolder
		TweenService:Create(pillar, TweenInfo.new(0.5), { Transparency = 0 }):Play()

		local cap = Instance.new("Part")
		cap.Anchored = true
		cap.CanCollide = false
		cap.CanQuery = false
		cap.CanTouch = false
		cap.Material = Enum.Material.Neon
		cap.Color = Color3.fromRGB(255, 225, 140)
		cap.Size = Vector3.new(3.6, 0.6, 3.6)
		cap.CFrame = CFrame.new(position + Vector3.new(0, 16.4, 0))
		cap.Transparency = 1
		cap.Parent = pillarFolder
		TweenService:Create(cap, TweenInfo.new(0.5), { Transparency = 0.1 }):Play()
	end

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 240, 200)
	light.Range = 60
	light.Brightness = 3
	light.Parent = pillarFolder

	task.delay(duration, function()
		for _, child in ipairs(pillarFolder:GetChildren()) do
			if child:IsA("BasePart") then
				TweenService:Create(child, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			end
		end
		task.delay(1, function()
			if pillarFolder.Parent then
				pillarFolder:Destroy()
			end
		end)
	end)

	f.classDamageMul = (f.classDamageMul or 1) * 0.25
	task.delay(duration, function()
		if f.classDamageMul then
			f.classDamageMul = f.classDamageMul * 4
		end
	end)

	if Fighters.toastRemote then
		Fighters.toastRemote:FireClient(player, "DIVINE REALM - enemies frozen 12s, your damage cut to 25%")
	end
end

function Fighters.ascension(player, dir)
	local f = fighters[player]
	if not f or f.classId ~= "Angelic" then
		return
	end
	local now = os.clock()
	if (f.cooldowns.Ascend or 0) > now then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Ascend = now + 12

	local aim = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if dir and dir.Magnitude > 0.1 then
		aim = Vector3.new(dir.X, 0, dir.Z)
	end
	if aim.Magnitude < 0.01 then
		aim = Vector3.new(0, 0, 1)
	end
	aim = aim.Unit

	root.AssemblyLinearVelocity = aim * 42 + Vector3.new(0, 52, 0)

	local sword = Fighters.swordFor(player)
	local damage = sword.damage * f.stats.damageMul * f.classDamageMul * 2

	task.delay(0.55, function()
		local character = player.Character
		local currentRoot = getRoot(player)
		local currentHumanoid = getHumanoid(player)
		if not character or not currentRoot or not currentHumanoid or currentHumanoid.Health <= 0 then
			return
		end
		Enemies.damageInRadius(currentRoot.Position, 12, damage, player)
		spawnBurst(Vector3.new(currentRoot.Position.X, 1.5, currentRoot.Position.Z), Color3.fromRGB(255, 250, 220), 12)
	end)
end

function Fighters.doubleJump(player)
	local f = fighters[player]
	if not f or not f.doubleJumpReady then
		return
	end
	local humanoid = getHumanoid(player)
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		return
	end

	f.doubleJumpReady = false
	local velocity = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(velocity.X, Config.PlayerDoubleJumpPower, velocity.Z)
	spawnBurst(root.Position, Color3.fromRGB(200, 230, 255), 4)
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
	local flatMove = Vector3.new(move.X, 0, move.Z)
	if flatMove.Magnitude < 0.01 then
		flatMove = Vector3.new(0, 0, 1)
	end
	flatMove = flatMove.Unit

	f.cooldowns.Dash = now + Config.Abilities.Dash.cooldown * f.stats.dashCooldownMul
	f.invulnUntil = now + Config.Abilities.Dash.invuln
	f.boostUntil = now + Config.Abilities.Dash.boostTime
	humanoid.WalkSpeed = Config.Abilities.Dash.boostSpeed

	root.AssemblyLinearVelocity = flatMove * Config.Abilities.Dash.power
		+ Vector3.new(0, Config.Abilities.Dash.lift, 0)
	spawnBurst(root.Position, Color3.fromRGB(120, 210, 255), 5)

	-- speed streaks left behind
	for i = 1, 6 do
		local streak = Instance.new("Part")
		streak.Anchored = true
		streak.CanCollide = false
		streak.CanQuery = false
		streak.CanTouch = false
		streak.Material = Enum.Material.Neon
		streak.Color = Color3.fromRGB(150, 225, 255)
		streak.Transparency = 0.3
		streak.Size = Vector3.new(0.3, 0.3, 1.5 + i * 0.6)
		local pos = root.Position - flatMove * (i * 2) + Vector3.new(0, 1.2 + (i % 3) * 0.7, 0)
		streak.CFrame = CFrame.lookAt(pos, pos + flatMove)
		streak.Parent = workspace
		TweenService:Create(streak, TweenInfo.new(0.35), {
			Transparency = 1,
			Size = streak.Size * 0.2,
		}):Play()
		task.delay(0.4, function()
			if streak.Parent then
				streak:Destroy()
			end
		end)
	end
end

-- Three white wind rings that orbit the player, fast, counter-clockwise.
local RING_SETTINGS = {
	{ radius = 6, height = 0.6, speed = 9 },
	{ radius = 9, height = 2.0, speed = 7.5 },
	{ radius = 12, height = 3.4, speed = 6 },
}

local windRng = Random.new(4321)

function destroySpinEffect(effect)
	if effect and effect.model and effect.model.Parent then
		effect.model:Destroy()
	end
end

local function createSpinEffect(root)
	local model = Instance.new("Model")
	model.Name = "SpinWind"
	model.Parent = workspace

	local rings = {}
	for _, setting in ipairs(RING_SETTINGS) do
		local hub = Instance.new("Part")
		hub.Name = "Hub"
		hub.Size = Vector3.new(0.2, 0.2, 0.2)
		hub.Transparency = 1
		hub.Anchored = true
		hub.CanCollide = false
		hub.CanQuery = false
		hub.CanTouch = false
		hub.CFrame = CFrame.new(root.Position + Vector3.new(0, setting.height, 0))
		hub.Parent = model
		if not model.PrimaryPart then
			model.PrimaryPart = hub
		end

		local segments = 34
		local circumference = 2 * math.pi * setting.radius
		-- Segments overlap so each ring reads as one continuous line.
		local segLength = (circumference / segments) * 1.65
		for i = 1, segments do
			local angle = (i / segments) * math.pi * 2
			local wobble = 1 + (windRng:NextNumber() - 0.5) * 0.07
			local radius = setting.radius * wobble
			local lift = (windRng:NextNumber() - 0.5) * 0.6
			local piece = Instance.new("Part")
			piece.Name = "Wind"
			piece.Size = Vector3.new(segLength * (0.92 + windRng:NextNumber() * 0.16), 0.24, 0.24)
			piece.Material = Enum.Material.Neon
			piece.Color = Color3.fromRGB(255, 255, 255)
			piece.Transparency = 0.05
			piece.Anchored = false
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			piece.CFrame = hub.CFrame
				* CFrame.new(math.cos(angle) * radius, lift, math.sin(angle) * radius)
				* CFrame.Angles(0, angle - math.pi / 2, 0)
			piece.Parent = model

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hub
			weld.Part1 = piece
			weld.Parent = piece
		end

		rings[#rings + 1] = {
			hub = hub,
			height = setting.height,
			speed = setting.speed,
			angle = 0,
		}
	end

	return { model = model, rings = rings, center = root.Position }
end

local function updateSpinEffect(effect, root, dt)
	local center = root and root.Position or effect.center
	for _, ring in ipairs(effect.rings) do
		ring.angle = ring.angle + ring.speed * dt
		ring.hub.CFrame = CFrame.new(center + Vector3.new(0, ring.height, 0))
			* CFrame.Angles(0, ring.angle, 0)
	end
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
	local root = getRoot(player)
	if not humanoid or humanoid.Health <= 0 or not root then
		return
	end
	f.cooldowns.Spin = now + Config.Abilities.Spin.cooldown
	f.spinningUntil = now + Config.Abilities.Spin.duration
	f.nextSpinTick = now

	if spinEffects[player] then
		destroySpinEffect(spinEffects[player])
	end
	spinEffects[player] = createSpinEffect(root)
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
	local out = { Dash = 0, Spin = 0, Slam = 0, Rally = 0, Hunter = 0, Rain = 0, Berserk = 0, Nova = 0, Meteor = 0, Chain = 0, Rush = 0, Consecrate = 0, Aegis = 0, Grenade = 0, Reinforce = 0, Airstrike = 0, Scythe = 0, Harvest = 0, Army = 0, Judgement = 0, Ascend = 0, Realm = 0 }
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
	f.crouched = false -- a respawn puts you back on your feet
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
		f.tier = 1
		f.scrap = 0
		f.killCount = 0
		f.aggro = {}
		f.hitCombo = 0
		f.hitComboExpire = 0
		local classDef = Classes.get(f.classId or "Knight")
		if classDef then
			f.stats.maxHp = maxHpFor(f, classDef)
			f.stats.walkSpeed = classDef.speed * ((Config.ActiveRule and Config.ActiveRule.playerSpeed) or 1)
			f.classDamageMul = classDef.damageMul
			f.classCooldownMul = 1 / classDef.swingMul
		end
		f.upgradeIds = {}
		f.nextSwing = 0
		f.invulnUntil = 0
		f.spinningUntil = 0
		f.down = false
		f.downUntil = 0
		f.cooldowns = { Dash = 0, Spin = 0, Slam = 0, Rally = 0, Hunter = 0, Rain = 0, Berserk = 0, Nova = 0, Meteor = 0, Chain = 0, Rush = 0, Consecrate = 0, Aegis = 0, Grenade = 0, Reinforce = 0, Airstrike = 0, Scythe = 0, Harvest = 0, Army = 0, Judgement = 0, Ascend = 0, Realm = 0 }

		local humanoid, character = getHumanoid(player)
		if humanoid and character then
			humanoid.MaxHealth = f.stats.maxHp
			humanoid.Health = f.stats.maxHp
			humanoid.WalkSpeed = f.stats.walkSpeed
			teleportToSpawn(player, math.random(-6, 6))
			refreshWeapon(player)
		else
			task.spawn(function()
				player:LoadCharacter()
			end)
		end
	end
end

-- ---------------------------- player animation ----------------------------
-- Roblox's default Animate script owns the joints, so a server-side arm swing gets
-- overwritten every frame. We take the rig over and drive it procedurally: walk,
-- idle sway and a real overhead swing that moves the arm with the sword.
local function rigFor(character)
	local existing = playerRigs[character]
	if existing then
		return existing
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not humanoid or not torso then
		return nil
	end

	local animate = character:FindFirstChild("Animate")
	if animate and animate:IsA("BaseScript") then
		animate.Disabled = true
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		-- destroying it is the only reliable way to stop the default idle, which
		-- would otherwise keep writing over the arm every frame
		animator:Destroy()
	end

	local rig = {
		humanoid = humanoid,
		root = character:FindFirstChild("HumanoidRootPart"),
		phase = math.random() * 6,
		rest = {},
	}
	local joints = {
		rs = torso:FindFirstChild("RightShoulder"),
		ls = torso:FindFirstChild("LeftShoulder"),
		rh = torso:FindFirstChild("RightHip"),
		lh = torso:FindFirstChild("LeftHip"),
	}
	for key, joint in pairs(joints) do
		rig[key] = joint
		rig.rest[key] = joint and joint.C0
	end
	playerRigs[character] = rig
	return rig
end

local function animatePlayerRig(character, dt)
	local rig = rigFor(character)
	if not rig or not rig.root or not rig.humanoid or rig.humanoid.Health <= 0 then
		return
	end

	local velocity = rig.root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local moving = speed > 2
	rig.phase = rig.phase + dt * (moving and math.clamp(speed * 0.45, 4, 15) or 1.6)
	local swing = math.sin(rig.phase)
	local factor = moving and 1 or 0.06
	local armSwing = swing * 0.55 * factor
	local now = os.clock()

	if rig.attackUntil and now < rig.attackUntil then
		local duration = rig.attackDuration or 0.22
		local t = math.clamp(1 - (rig.attackUntil - now) / duration, 0, 1)
		local arc = math.sin(t * math.pi)
		if rig.rs then
			rig.rs.C0 = rig.rest.rs * CFrame.Angles(-2.3 * arc, 0, -0.55 * arc)
		end
		if rig.ls then
			rig.ls.C0 = rig.rest.ls * CFrame.Angles(-0.5 * arc, 0, 0.2 * arc)
		end
	else
		if rig.rs then
			rig.rs.C0 = rig.rest.rs * CFrame.Angles(-armSwing, 0, 0)
		end
		if rig.ls then
			rig.ls.C0 = rig.rest.ls * CFrame.Angles(armSwing, 0, 0)
		end
	end

	if rig.rh then
		rig.rh.C0 = rig.rest.rh * CFrame.Angles(swing * 0.6 * factor, 0, 0)
	end
	if rig.lh then
		rig.lh.C0 = rig.rest.lh * CFrame.Angles(-swing * 0.6 * factor, 0, 0)
	end
end

function Fighters.update(dt)
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			animatePlayerRig(character, dt)
		end
	end

	for player, f in pairs(fighters) do
		local root = getRoot(player)
		if root and root.Position.Y < -80 then
			teleportToSpawn(player, 0)
		end

		if not f.doubleJumpReady then
			local humanoid = getHumanoid(player)
			if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
				f.doubleJumpReady = true
			end
		end

		if f.reloadEnds and now >= f.reloadEnds then
			f.reloadEnds = nil
			f.ammo = f.magSize
			if Fighters.toastRemote then
				Fighters.toastRemote:FireClient(player, "RELOADED")
			end
		end

		if f.slowUntil and now > f.slowUntil then
			f.slowUntil = nil
			local humanoid = getHumanoid(player)
			if humanoid and (not f.boostUntil or now > f.boostUntil) then
				humanoid.WalkSpeed = f.stats.walkSpeed
			end
		end

		if f.boostUntil and now > f.boostUntil then
			f.boostUntil = nil
			local humanoid = getHumanoid(player)
			if humanoid and (not f.slowUntil or now > f.slowUntil) then
				humanoid.WalkSpeed = f.stats.walkSpeed
			end
		end

		if f.down and Fighters.reviveEnabled and now >= f.downUntil then
			f.down = false
			task.spawn(function()
				player:LoadCharacter()
			end)
		end

		local effect = spinEffects[player]
		if effect then
			if now >= f.spinningUntil then
				destroySpinEffect(effect)
				spinEffects[player] = nil
			else
				updateSpinEffect(effect, getRoot(player), dt)
			end
		end

		if now < f.spinningUntil and now >= f.nextSpinTick then
			f.nextSpinTick = now + Config.Abilities.Spin.tick
			local root = getRoot(player)
			local humanoid = getHumanoid(player)
			if root and humanoid and humanoid.Health > 0 then
				Enemies.damageInRadius(root.Position, Config.Abilities.Spin.radius, Config.Abilities.Spin.damage * f.stats.spinMul, player)
			end
		end
	end
end

return Fighters

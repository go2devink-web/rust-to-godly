-- RUST TO GODLY - all the tuning numbers live here.
-- Change a number, press Play again, and the game plays differently.
local Config = {}

-- Dungeons. Only the keep is open today; the selector in the HUD is wired for future ones.
Config.Dungeons = {
	{ id = "keep", name = "The Keep", desc = "Ten rooms, ending with the Castle Ogre.", unlocked = true },
	{ id = "crypt", name = "Frozen Crypt", desc = "A colder dungeon. Coming later.", unlocked = false },
}
Config.DefaultDungeon = "keep"

Config.MaxRooms = 10
Config.LobbyTime = 9
Config.UpgradeTime = 18
Config.EndTime = 9
Config.ReviveTime = 4

-- Put the id of your "Godly Sword" game pass here (README explains how to make one).
Config.GodlyGamePassID = 0

-- Game-pass class: Angelic. 0 = pass not created yet. While the id is 0 and the
-- testing flag below is true, every player gets the class so it can be tried.
Config.GamePassClassID = 0
Config.GamePassClassPrice = 500 -- Robux. Set when you create the pass; recorded here for reference.
Config.GamePassClassFreeForTesting = true

-- Testing switch: set this to true to hand the Godly Sword to everyone (before you
-- have a game pass id), or leave false to keep it exclusive to pass owners.
Config.GodlyFreeForTesting = false

-- player
Config.PlayerMaxHP = 500 -- base health before armor and class bonuses
Config.PlayerWalkSpeed = 20
Config.PlayerJumpPower = 52
Config.PlayerDoubleJumpPower = 58
Config.HealBetweenRooms = 300

-- Armor tiers, bought with monster coins during a run. hp is the bonus it adds.
Config.Armor = {
	{ tier = 1, name = "Rusty Armor", price = 50, hp = 75, color = Color3.fromRGB(150, 120, 90) },
	{ tier = 2, name = "Silver Armor", price = 100, hp = 125, color = Color3.fromRGB(215, 220, 235) },
	{ tier = 3, name = "Diamond Armor", price = 200, hp = 250, color = Color3.fromRGB(120, 235, 255) },
	{ tier = 4, name = "Radioactive Armor", price = 500, hp = 400, color = Color3.fromRGB(150, 255, 90) },
	{ tier = 5, name = "Godly Armor", price = 0, hp = 600, color = Color3.fromRGB(255, 215, 90), robux = true },
}

function Config.armorForTier(tier)
	if not tier or tier < 1 then
		return nil
	end
	return Config.Armor[tier]
end

function Config.armorBonus(tier)
	local def = Config.armorForTier(tier)
	return def and def.hp or 0
end

-- Sword tiers, weakest first. Buy them with monster coins during a run.
Config.SwordPrices = {
	[2] = 30, -- Silver
	[3] = 100, -- Diamond
	[4] = 200, -- Radioactive
}

Config.Swords = {
	{
		id = "rusty",
		name = "Rusty Sword",
		damage = 14,
		cooldown = 0.5,
		range = 9,
		color = Color3.fromRGB(165, 135, 100),
		glow = Color3.fromRGB(120, 90, 60),
	},
	{
		id = "silver",
		name = "Silver Sword",
		damage = 22,
		cooldown = 0.45,
		range = 9.5,
		color = Color3.fromRGB(220, 225, 240),
		glow = Color3.fromRGB(180, 215, 255),
	},
	{
		id = "diamond",
		name = "Diamond Sword",
		damage = 32,
		cooldown = 0.4,
		range = 10,
		color = Color3.fromRGB(120, 235, 255),
		glow = Color3.fromRGB(90, 220, 255),
	},
	{
		id = "radioactive",
		name = "Radioactive Sword",
		damage = 46,
		cooldown = 0.35,
		range = 10.5,
		color = Color3.fromRGB(150, 255, 90),
		glow = Color3.fromRGB(120, 255, 40),
	},
	{
		id = "godly",
		name = "Godly Sword",
		damage = 70,
		cooldown = 0.3,
		range = 12,
		color = Color3.fromRGB(255, 215, 90),
		glow = Color3.fromRGB(255, 240, 160),
	},
}

-- Which sword the room gives you. The boss rooms keep the radioactive sword.
Config.SwingDuration = 0.22
Config.SwingHitDelay = 0.08
Config.SwingArcDegrees = 110

Config.Abilities = {
	Dash = { cooldown = 3, power = 92, lift = 14, invuln = 0.4, boostSpeed = 34, boostTime = 1.2 },
	Spin = { cooldown = 9, damage = 15, radius = 13, duration = 1.3, tick = 0.2 },
	Slam = { cooldown = 11, damage = 45, radius = 15 },
	Rally = { cooldown = 28, heal = 250 },
}

Config.EnemySpawnPoints = {
	Vector3.new(-64, 4, -64),
	Vector3.new(64, 4, -64),
	Vector3.new(-64, 4, 64),
	Vector3.new(64, 4, 64),
}
Config.PlayerSpawn = Vector3.new(0, 5, 58)

function Config.roomEnemyCount(room)
	return math.min(6 + room * 2, 20)
end

function Config.enemyHPGrowth(room)
	return 1 + 0.32 * (room - 1)
end

function Config.swordForTier(tier)
	local index = math.clamp(tier or 1, 1, #Config.Swords)
	return Config.Swords[index]
end

return Config

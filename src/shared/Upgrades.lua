-- The upgrade pool. After every room the player picks one of three cards.
-- "apply" changes that player's stats table on the server.
local Upgrades = {}

Upgrades.list = {
	{
		id = "sharp",
		name = "Sharpened Edge",
		desc = "+25% sword damage",
		color = Color3.fromRGB(255, 130, 110),
		apply = function(stats)
			stats.damageMul = stats.damageMul * 1.25
		end,
	},
	{
		id = "swift",
		name = "Quick Hands",
		desc = "+25% swing speed",
		color = Color3.fromRGB(255, 215, 120),
		apply = function(stats)
			stats.cooldownMul = stats.cooldownMul * 0.8
		end,
	},
	{
		id = "reach",
		name = "Long Reach",
		desc = "+2 sword range",
		color = Color3.fromRGB(170, 220, 255),
		apply = function(stats)
			stats.rangeBonus = stats.rangeBonus + 2
		end,
	},
	{
		id = "leech",
		name = "Vampiric Blade",
		desc = "Heal 25 HP per kill",
		color = Color3.fromRGB(255, 95, 150),
		apply = function(stats)
			stats.lifesteal = stats.lifesteal + 25
		end,
	},
	{
		id = "whirl",
		name = "Whirlwind Mastery",
		desc = "+45% sword spin damage",
		color = Color3.fromRGB(200, 170, 255),
		apply = function(stats)
			stats.spinMul = stats.spinMul * 1.45
		end,
	},
	{
		id = "quake",
		name = "Groundbreaker",
		desc = "+40% slam damage and size",
		color = Color3.fromRGB(255, 170, 90),
		apply = function(stats)
			stats.slamMul = stats.slamMul * 1.4
			stats.slamRadius = stats.slamRadius + 3
		end,
	},
	{
		id = "feet",
		name = "Fleet Foot",
		desc = "+3 walk speed",
		color = Color3.fromRGB(150, 255, 200),
		apply = function(stats)
			stats.walkSpeed = stats.walkSpeed + 3
		end,
	},
	{
		id = "vigor",
		name = "Blessed Vigor",
		desc = "+400 max HP, heals you",
		color = Color3.fromRGB(140, 255, 160),
		apply = function(stats)
			stats.maxHp = stats.maxHp + 400
		end,
	},
	{
		id = "iron",
		name = "Iron Skin",
		desc = "Take 20% less damage",
		color = Color3.fromRGB(180, 190, 210),
		apply = function(stats)
			stats.damageTakenMul = stats.damageTakenMul * 0.8
		end,
	},
	{
		id = "crit",
		name = "Critical Eye",
		desc = "+10% crit chance, +25% crit damage",
		color = Color3.fromRGB(255, 214, 120),
		apply = function(stats)
			stats.critChance = stats.critChance + 0.1
			stats.critMultiplier = stats.critMultiplier + 0.25
		end,
	},
	{
		id = "momentum",
		name = "Battle Momentum",
		desc = "-30% dash cooldown",
		color = Color3.fromRGB(120, 255, 230),
		apply = function(stats)
			stats.dashCooldownMul = stats.dashCooldownMul * 0.7
		end,
	},
	{
		id = "devotion",
		name = "Devotion",
		desc = "Rally heals more, recharges faster",
		color = Color3.fromRGB(255, 240, 180),
		apply = function(stats)
			stats.rallyHeal = stats.rallyHeal + 150
			stats.rallyCooldownMul = stats.rallyCooldownMul * 0.7
		end,
	},
	{
		id = "executioner",
		name = "Executioner",
		desc = "+70% damage to wounded enemies",
		color = Color3.fromRGB(220, 60, 60),
		apply = function(stats)
			stats.executeBonus = stats.executeBonus + 0.7
		end,
	},
	{
		id = "brutality",
		name = "Brutality",
		desc = "+40% sword damage",
		color = Color3.fromRGB(255, 90, 70),
		apply = function(stats)
			stats.damageMul = stats.damageMul * 1.4
		end,
	},
	{
		id = "frenzy",
		name = "Frenzy",
		desc = "+20% swing speed",
		color = Color3.fromRGB(255, 190, 120),
		apply = function(stats)
			stats.cooldownMul = stats.cooldownMul * 0.8
		end,
	},
	{
		id = "longarm",
		name = "Long Arm",
		desc = "+3 sword range",
		color = Color3.fromRGB(160, 200, 255),
		apply = function(stats)
			stats.rangeBonus = stats.rangeBonus + 3
		end,
	},
	{
		id = "titan",
		name = "Titan Blood",
		desc = "+400 max HP",
		color = Color3.fromRGB(120, 220, 150),
		apply = function(stats)
			stats.maxHp = stats.maxHp + 400
		end,
	},
	{
		id = "stone",
		name = "Stone Skin",
		desc = "Take 15% less damage",
		color = Color3.fromRGB(160, 170, 190),
		apply = function(stats)
			stats.damageTakenMul = stats.damageTakenMul * 0.85
		end,
	},
	{
		id = "bloodthirst",
		name = "Bloodthirst",
		desc = "Heal 15 HP per kill",
		color = Color3.fromRGB(230, 70, 110),
		apply = function(stats)
			stats.lifesteal = stats.lifesteal + 15
		end,
	},
	{
		id = "headsman",
		name = "Headsman",
		desc = "+100% damage to wounded enemies",
		color = Color3.fromRGB(255, 40, 40),
		apply = function(stats)
			stats.executeBonus = stats.executeBonus + 1
		end,
	},
	{
		id = "swiftness",
		name = "Swiftness",
		desc = "+4 walk speed",
		color = Color3.fromRGB(150, 255, 210),
		apply = function(stats)
			stats.walkSpeed = stats.walkSpeed + 4
		end,
	},
}

function Upgrades.byId(id)
	for _, upgrade in ipairs(Upgrades.list) do
		if upgrade.id == id then
			return upgrade
		end
	end
	return nil
end

function Upgrades.roll(count, rng, owned)
	local pool = {}
	for _, upgrade in ipairs(Upgrades.list) do
		local allow = true
		if owned then
			for _, ownedId in ipairs(owned) do
				if ownedId == upgrade.id then
					allow = false
					break
				end
			end
		end
		if allow then
			pool[#pool + 1] = upgrade
		end
	end

	local picked = {}
	while #picked < count and #pool > 0 do
		local index = rng:NextInteger(1, #pool)
		picked[#picked + 1] = pool[index]
		table.remove(pool, index)
	end
	return picked
end

return Upgrades

-- Class definitions shared by server (stats, rolls) and client (the chest UI).
local Classes = {}

Classes.rollCost = 75
Classes.duplicateRefund = 25

Classes.list = {
	Knight = {
		id = "Knight",
		name = "Knight",
		rarity = "Starter",
		color = Color3.fromRGB(214, 202, 176),
		desc = "Balanced sword fighter. Always owned.",
		hpBonus = 0,
		speed = 20,
		damageMul = 1,
		swingMul = 1,
	},
	Archer = {
		id = "Archer",
		name = "Archer",
		rarity = "Uncommon",
		color = Color3.fromRGB(120, 220, 140),
		desc = "Light and quick. Faster swings, less health.",
		hpBonus = -100,
		speed = 24,
		damageMul = 0.9,
		swingMul = 1.25,
		weight = 42,
	},
	Mage = {
		id = "Mage",
		name = "Mage",
		rarity = "Rare",
		color = Color3.fromRGB(140, 170, 255),
		desc = "Slow caster. Huge area damage, fragile.",
		hpBonus = 200,
		speed = 16,
		damageMul = 1.3,
		swingMul = 0.85,
		weight = 32,
	},
	Paladin = {
		id = "Paladin",
		name = "Paladin",
		rarity = "Epic",
		color = Color3.fromRGB(255, 215, 120),
		desc = "Armoured and steady. The biggest health pool.",
		hpBonus = 400,
		speed = 18,
		damageMul = 1.05,
		swingMul = 0.95,
		weight = 22,
	},
	Necromancer = {
		id = "Necromancer",
		name = "Necromancer",
		rarity = "Legendary",
		color = Color3.fromRGB(200, 120, 255),
		desc = "Grim reaper. Kills raise servants that fight for you.",
		hpBonus = 100,
		speed = 21,
		damageMul = 1.45,
		swingMul = 1.05,
		weight = 1,
	},
	Soldier = {
		id = "Soldier",
		name = "Soldier",
		rarity = "Epic",
		color = Color3.fromRGB(140, 170, 120),
		desc = "Modern operator. Rifle, grenades, airstrikes.",
		hpBonus = -200,
		speed = 22,
		damageMul = 1,
		swingMul = 1,
		weight = 3,
	},
	Angelic = {
		id = "Angelic",
		name = "Angelic",
		rarity = "Game Pass",
		color = Color3.fromRGB(255, 245, 205),
		desc = "Heaven-forged knight. Radiant greatsword, wings, seraphic form.",
		hpBonus = 500,
		speed = 20,
		damageMul = 1.15,
		swingMul = 1,
	},
}

-- Everything the chest can roll (Knight is the free starter).
Classes.rollable = { "Archer", "Mage", "Paladin", "Necromancer", "Soldier" }

-- Which ability sits on E / Q / R for each class.
Classes.abilityInfo = {
	Dash = { label = "SPRINT", hotkey = "SHIFT", color = Color3.fromRGB(120, 210, 255) },
	spin = { label = "SWORD SPIN", hotkey = "E", color = Color3.fromRGB(200, 180, 255) },
	slam = { label = "GROUND SLAM", hotkey = "Q", color = Color3.fromRGB(255, 175, 90) },
	rally = { label = "RALLY", hotkey = "R", color = Color3.fromRGB(140, 240, 160) },
	hunter = { label = "HUNTER'S SHOT", hotkey = "E", color = Color3.fromRGB(255, 215, 90) },
	rain = { label = "ARROW RAIN", hotkey = "Q", color = Color3.fromRGB(150, 240, 255) },
	berserk = { label = "BERSERK", hotkey = "R", color = Color3.fromRGB(255, 110, 110) },
	nova = { label = "FROST NOVA", hotkey = "E", color = Color3.fromRGB(150, 240, 255) },
	meteor = { label = "METEOR", hotkey = "Q", color = Color3.fromRGB(255, 140, 60) },
	chain = { label = "CHAIN LIGHTNING", hotkey = "R", color = Color3.fromRGB(180, 200, 255) },
	bash = { label = "SHIELD BASH", hotkey = "E", color = Color3.fromRGB(255, 215, 120) },
	consecrate = { label = "CONSECRATION", hotkey = "Q", color = Color3.fromRGB(255, 235, 170) },
	aegis = { label = "AEGIS", hotkey = "R", color = Color3.fromRGB(230, 210, 140) },
	rush = { label = "RAPID STRIKES", hotkey = "E", color = Color3.fromRGB(255, 190, 110) },
	drain = { label = "SOUL DRAIN", hotkey = "E", color = Color3.fromRGB(160, 255, 150) },
	deathnova = { label = "DEATH NOVA", hotkey = "Q", color = Color3.fromRGB(200, 120, 255) },
	raise = { label = "RAISE DEAD", hotkey = "R", color = Color3.fromRGB(150, 255, 140) },
	scythe = { label = "SCYTHE DASH", hotkey = "E", color = Color3.fromRGB(170, 255, 190) },
	harvest = { label = "SOUL HARVEST", hotkey = "Q", color = Color3.fromRGB(140, 255, 200) },
	army = { label = "ARMY OF THE DEAD", hotkey = "R", color = Color3.fromRGB(180, 140, 255) },
	grenade = { label = "FRAG GRENADE", hotkey = "E", color = Color3.fromRGB(255, 170, 90) },
	reinforce = { label = "REINFORCEMENTS", hotkey = "Q", color = Color3.fromRGB(150, 200, 255) },
	airstrike = { label = "AIRSTRIKE", hotkey = "R", color = Color3.fromRGB(255, 120, 80) },
	breath = { label = "RADIANT WAVE", hotkey = "E", color = Color3.fromRGB(255, 245, 200) },
	leap = { label = "ASCENSION", hotkey = "Q", color = Color3.fromRGB(240, 245, 255) },
	dragon = { label = "SERAPHIC FORM", hotkey = "R", color = Color3.fromRGB(255, 235, 170) },
	judgement = { label = "DIVINE JUDGEMENT", hotkey = "E", color = Color3.fromRGB(255, 230, 140) },
	ascend = { label = "ASCENSION", hotkey = "Q", color = Color3.fromRGB(240, 245, 255) },
	realm = { label = "DIVINE REALM", hotkey = "R", color = Color3.fromRGB(255, 250, 220) },
}

Classes.list.Knight.abilities = { E = "spin", Q = "slam", R = "rally" }
Classes.list.Archer.abilities = { E = "hunter", Q = "rain", R = "berserk" }
Classes.list.Mage.abilities = { E = "nova", Q = "meteor", R = "chain" }
Classes.list.Paladin.abilities = { E = "rush", Q = "consecrate", R = "aegis" }
Classes.list.Necromancer.abilities = { E = "scythe", Q = "harvest", R = "army" }
Classes.list.Soldier.abilities = { E = "grenade", Q = "reinforce", R = "airstrike" }
Classes.list.Angelic.abilities = { E = "judgement", Q = "ascend", R = "realm" }

function Classes.get(id)
	return Classes.list[id]
end

function Classes.roll(rng)
	local total = 0
	for _, id in ipairs(Classes.rollable) do
		total = total + Classes.list[id].weight
	end

	local pick = rng:NextNumber() * total
	local running = 0
	for _, id in ipairs(Classes.rollable) do
		running = running + Classes.list[id].weight
		if pick <= running then
			return Classes.list[id]
		end
	end

	return Classes.list[Classes.rollable[#Classes.rollable]]
end

function Classes.oddsText()
	local total = 0
	for _, id in ipairs(Classes.rollable) do
		total = total + Classes.list[id].weight
	end

	local parts = {}
	for _, id in ipairs(Classes.rollable) do
		local def = Classes.list[id]
		parts[#parts + 1] = def.name .. " " .. math.floor(def.weight / total * 100 + 0.5) .. "%"
	end
	return table.concat(parts, "   -   ")
end

return Classes

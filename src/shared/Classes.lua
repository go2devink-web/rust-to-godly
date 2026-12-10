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
		hp = 1000,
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
		hp = 850,
		speed = 24,
		damageMul = 0.9,
		swingMul = 1.25,
		weight = 40,
	},
	Mage = {
		id = "Mage",
		name = "Mage",
		rarity = "Rare",
		color = Color3.fromRGB(140, 170, 255),
		desc = "Heavy hits, slow hands. Extra health.",
		hp = 1250,
		speed = 17,
		damageMul = 1.3,
		swingMul = 0.85,
		weight = 30,
	},
	Paladin = {
		id = "Paladin",
		name = "Paladin",
		rarity = "Epic",
		color = Color3.fromRGB(255, 215, 120),
		desc = "Armoured and steady. The biggest health pool.",
		hp = 1400,
		speed = 18,
		damageMul = 1.05,
		swingMul = 0.95,
		weight = 20,
	},
	Necromancer = {
		id = "Necromancer",
		name = "Necromancer",
		rarity = "Legendary",
		color = Color3.fromRGB(200, 120, 255),
		desc = "Glass cannon. Highest damage in the keep.",
		hp = 1050,
		speed = 21,
		damageMul = 1.45,
		swingMul = 1.05,
		weight = 10,
	},
}

-- Everything the chest can roll (Knight is the free starter).
Classes.rollable = { "Archer", "Mage", "Paladin", "Necromancer" }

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
	local parts = {}
	for _, id in ipairs(Classes.rollable) do
		local def = Classes.list[id]
		parts[#parts + 1] = def.name .. " " .. def.weight .. "%"
	end
	return table.concat(parts, "   -   ")
end

return Classes

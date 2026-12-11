-- RUST TO GODLY - all the tuning numbers live here.
-- Change a number, press Play again, and the game plays differently.
local Config = {}

-- Dungeons. Each one carries its own look (theme), enemy mix and boss.
-- Add another entry here and the MAP panel picks it up automatically.
Config.Dungeons = {
	{
		id = "keep",
		rule = { id = "steady", name = "STEADY HALL", text = "No special rule. The baseline dungeon." },
		name = "The Keep",
		desc = "Ten rooms, ending with the Castle Ogre.",
		bossKind = "Boss",
		bossName = "CASTLE OGRE",
		bossToast = "THE CASTLE OGRE AWAKENS",
		bossGuardToast = "THE OGRE SUMMONS ITS GUARD",
		victoryToast = "THE KEEP IS CLEARED - VICTORY!",
		theme = {
			stone = Color3.fromRGB(108, 104, 96),
			stoneDark = Color3.fromRGB(62, 59, 55),
			stoneLight = Color3.fromRGB(140, 135, 125),
			fire = Color3.fromRGB(255, 150, 60),
			accent = Color3.fromRGB(232, 190, 96),
			floor = Color3.fromRGB(92, 88, 82),
			seam = Color3.fromRGB(62, 59, 55),
			roof = Color3.fromRGB(92, 52, 58),
			gateGlow = Color3.fromRGB(255, 90, 90),
			spawnPad = Color3.fromRGB(196, 168, 110),
			floorMaterial = Enum.Material.Slate,
			wallMaterial = Enum.Material.Brick,
			ambient = Color3.fromRGB(70, 62, 66),
			outdoorAmbient = Color3.fromRGB(86, 76, 84),
			brightness = 2,
			clockTime = 17.4,
			fogColor = Color3.fromRGB(70, 58, 62),
			bossFog = Color3.fromRGB(70, 30, 34),
			bossAmbient = Color3.fromRGB(80, 50, 50),
			fogStart = 180,
			fogEnd = 620,
			atmosphereDensity = 0.32,
			atmosphereColor = Color3.fromRGB(199, 190, 178),
			atmosphereDecay = Color3.fromRGB(104, 110, 124),
			haze = 1.4,
			bloom = 0.75,
			tint = Color3.fromRGB(255, 246, 232),
		},
	},
	{
		id = "crypt",
		rule = { id = "cold", name = "BITTER COLD", text = "You move 15% slower.", playerSpeed = 0.85 },
		name = "Frozen Crypt",
		desc = "Ten frozen rooms, ending with the Bone Lord.",
		requires = "keep",
		bossKind = "IceWarden",
		bossName = "THE ICE WARDEN",
		bossToast = "THE ICE WARDEN RISES - IT CANNOT SEE, BUT IT HEARS",
		bossGuardToast = "IT HEARD YOU. IT IS COMING",
		victoryToast = "THE CRYPT IS CLEARED - VICTORY!",
		theme = {
			ice = true,
			half = 112, -- bigger floor than the keep: 122% width, ~55% more fighting area
			stone = Color3.fromRGB(78, 88, 108),
			stoneDark = Color3.fromRGB(40, 48, 64),
			stoneLight = Color3.fromRGB(148, 166, 192),
			fire = Color3.fromRGB(140, 220, 255),
			accent = Color3.fromRGB(190, 230, 255),
			floor = Color3.fromRGB(52, 62, 80),
			seam = Color3.fromRGB(32, 38, 52),
			roof = Color3.fromRGB(58, 70, 96),
			gateGlow = Color3.fromRGB(120, 200, 255),
			spawnPad = Color3.fromRGB(150, 190, 220),
			floorMaterial = Enum.Material.Ice,
			wallMaterial = Enum.Material.Marble,
			ambient = Color3.fromRGB(40, 52, 74),
			outdoorAmbient = Color3.fromRGB(54, 68, 92),
			brightness = 1.4,
			clockTime = 0.6,
			fogColor = Color3.fromRGB(26, 36, 54),
			bossFog = Color3.fromRGB(14, 24, 44),
			bossAmbient = Color3.fromRGB(28, 44, 70),
			fogStart = 120,
			fogEnd = 420,
			atmosphereDensity = 0.55,
			atmosphereColor = Color3.fromRGB(176, 198, 222),
			atmosphereDecay = Color3.fromRGB(70, 86, 110),
			haze = 2,
			bloom = 0.9,
			tint = Color3.fromRGB(226, 238, 255),
		},
	},
	{
		id = "underworld",
		rule = { id = "souls", name = "SOUL DRAIN", text = "No healing between rooms.", noHeal = true },
		name = "The Underworld",
		desc = "Ten dead rooms, ending with the Bone Lord.",
		requires = "crypt",
		bossKind = "BoneLord",		bossName = "THE BONE LORD",
		bossToast = "THE BONE LORD RISES FROM THE DEEP",
		bossGuardToast = "THE DEAD ANSWER THEIR KING",
		victoryToast = "THE UNDERWORLD IS SILENT - VICTORY!",
		theme = {
			underworld = true,
			half = 96,			stone = Color3.fromRGB(58, 50, 64),
			stoneDark = Color3.fromRGB(30, 26, 36),
			stoneLight = Color3.fromRGB(96, 86, 108),
			fire = Color3.fromRGB(110, 255, 170),
			accent = Color3.fromRGB(150, 255, 200),
			floor = Color3.fromRGB(42, 36, 46),
			seam = Color3.fromRGB(22, 18, 26),
			roof = Color3.fromRGB(90, 40, 96),
			gateGlow = Color3.fromRGB(255, 80, 110),
			spawnPad = Color3.fromRGB(150, 230, 180),
			floorMaterial = Enum.Material.Basalt,
			wallMaterial = Enum.Material.Slate,
			ambient = Color3.fromRGB(46, 38, 56),
			outdoorAmbient = Color3.fromRGB(56, 46, 68),
			brightness = 1,
			clockTime = 0.4,
			fogColor = Color3.fromRGB(32, 24, 40),
			bossFog = Color3.fromRGB(60, 20, 40),
			bossAmbient = Color3.fromRGB(70, 40, 70),
			fogStart = 130,
			fogEnd = 430,
			atmosphereDensity = 0.5,
			atmosphereColor = Color3.fromRGB(200, 190, 220),
			atmosphereDecay = Color3.fromRGB(60, 44, 70),
			haze = 1.9,
			bloom = 1,
			tint = Color3.fromRGB(232, 226, 255),
		},
	},
	{
		id = "storm",
		rule = { id = "gale", name = "GALE", text = "Tailwind: you and the enemies both move faster.", playerSpeed = 1.15, enemySpeed = 1.1 },
		name = "The Storm Spire",
		desc = "Ten windswept rooms, ending with the Storm Sovereign.",
		requires = "underworld",
		bossKind = "StormSovereign",
		bossName = "THE STORM SOVEREIGN",
		bossToast = "THE STORM SOVEREIGN CALLS THE THUNDER",
		bossGuardToast = "THE SPIRE ANSWERS ITS KING",
		victoryToast = "THE STORM IS BROKEN - VICTORY!",
		theme = {
			storm = true,
			half = 104,
			stone = Color3.fromRGB(196, 202, 214),
			stoneDark = Color3.fromRGB(120, 132, 152),
			stoneLight = Color3.fromRGB(238, 242, 250),
			fire = Color3.fromRGB(150, 215, 255),
			accent = Color3.fromRGB(240, 214, 140),
			floor = Color3.fromRGB(168, 176, 192),
			seam = Color3.fromRGB(104, 116, 138),
			roof = Color3.fromRGB(70, 120, 200),
			gateGlow = Color3.fromRGB(120, 200, 255),
			spawnPad = Color3.fromRGB(210, 224, 244),
			floorMaterial = Enum.Material.Marble,
			wallMaterial = Enum.Material.Marble,
			ambient = Color3.fromRGB(150, 165, 190),
			outdoorAmbient = Color3.fromRGB(170, 185, 210),
			brightness = 3.2,
			clockTime = 13.2,
			fogColor = Color3.fromRGB(196, 210, 232),
			bossFog = Color3.fromRGB(72, 96, 150),
			bossAmbient = Color3.fromRGB(120, 140, 180),
			fogStart = 220,
			fogEnd = 720,
			atmosphereDensity = 0.28,
			atmosphereColor = Color3.fromRGB(226, 236, 250),
			atmosphereDecay = Color3.fromRGB(120, 150, 200),
			haze = 1.1,
			bloom = 0.7,
			tint = Color3.fromRGB(246, 250, 255),
		},
	},
	{
		id = "sunken",
		rule = { id = "flooded", name = "FLOODED", text = "Waist-deep water: you move 20% slower.", playerSpeed = 0.8 },
		name = "The Sunken Cathedral",
		desc = "Ten flooded rooms, ending with the Drowned Abbot.",
		requires = "storm",
		bossKind = "DrownedAbbot",
		bossName = "THE DROWNED ABBOT",
		bossToast = "THE DROWNED ABBOT RISES FROM THE FONT",
		bossGuardToast = "THE CONGREGATION ANSWERS",
		victoryToast = "THE CATHEDRAL DRAINS - VICTORY!",
		theme = {
			water = true,
			half = 98,
			stone = Color3.fromRGB(96, 128, 130),
			stoneDark = Color3.fromRGB(44, 68, 72),
			stoneLight = Color3.fromRGB(158, 190, 190),
			fire = Color3.fromRGB(120, 235, 215),
			accent = Color3.fromRGB(198, 236, 226),
			floor = Color3.fromRGB(58, 84, 88),
			seam = Color3.fromRGB(34, 52, 56),
			roof = Color3.fromRGB(50, 96, 108),
			gateGlow = Color3.fromRGB(110, 220, 200),
			spawnPad = Color3.fromRGB(170, 214, 206),
			floorMaterial = Enum.Material.Slate,
			wallMaterial = Enum.Material.Marble,
			ambient = Color3.fromRGB(58, 84, 88),
			outdoorAmbient = Color3.fromRGB(70, 98, 102),
			brightness = 1.7,
			clockTime = 20.4,
			fogColor = Color3.fromRGB(36, 62, 66),
			bossFog = Color3.fromRGB(20, 46, 52),
			bossAmbient = Color3.fromRGB(36, 62, 70),
			fogStart = 110,
			fogEnd = 420,
			atmosphereDensity = 0.5,
			atmosphereColor = Color3.fromRGB(170, 206, 206),
			atmosphereDecay = Color3.fromRGB(50, 82, 88),
			haze = 1.9,
			bloom = 0.85,
			tint = Color3.fromRGB(220, 244, 240),
		},
	},
	{
		id = "blood",
		rule = { id = "bleeding", name = "BLEEDING", text = "You start every run with 15% less max HP.", playerHp = 0.85 },
		name = "The Crimson Court",
		desc = "Ten halls of red marble, ending with the Blood Count.",
		requires = "sunken",
		bossKind = "BloodCount",
		bossName = "THE BLOOD COUNT",
		bossToast = "THE BLOOD COUNT DESCENDS FROM HIS THRONE",
		bossGuardToast = "THE COURT RISES",
		victoryToast = "THE COURT IS EMPTY - VICTORY!",
		theme = {
			blood = true,
			half = 94,
			stone = Color3.fromRGB(96, 52, 58),
			stoneDark = Color3.fromRGB(48, 22, 28),
			stoneLight = Color3.fromRGB(160, 96, 100),
			fire = Color3.fromRGB(255, 90, 90),
			accent = Color3.fromRGB(238, 200, 120),
			floor = Color3.fromRGB(58, 30, 34),
			seam = Color3.fromRGB(34, 16, 20),
			roof = Color3.fromRGB(120, 30, 44),
			gateGlow = Color3.fromRGB(255, 60, 60),
			spawnPad = Color3.fromRGB(180, 120, 110),
			floorMaterial = Enum.Material.Marble,
			wallMaterial = Enum.Material.Brick,
			ambient = Color3.fromRGB(64, 32, 38),
			outdoorAmbient = Color3.fromRGB(74, 38, 44),
			brightness = 1.4,
			clockTime = 0.6,
			fogColor = Color3.fromRGB(48, 16, 22),
			bossFog = Color3.fromRGB(80, 12, 20),
			bossAmbient = Color3.fromRGB(80, 30, 36),
			fogStart = 130,
			fogEnd = 460,
			atmosphereDensity = 0.42,
			atmosphereColor = Color3.fromRGB(220, 170, 170),
			atmosphereDecay = Color3.fromRGB(80, 40, 44),
			haze = 1.6,
			bloom = 1,
			tint = Color3.fromRGB(255, 232, 232),
		},
	},
	{
		id = "ash",
		rule = { id = "scorching", name = "SCORCHING", text = "Enemies hit 15% harder.", enemyDamage = 1.15 },
		name = "The Ashen Wastes",
		desc = "Ten burnt rooms, ending with the Ashen Colossus.",
		requires = "blood",
		bossKind = "AshenColossus",
		bossName = "THE ASHEN COLOSSUS",
		bossToast = "THE ASHEN COLOSSUS CRACKS OPEN",
		bossGuardToast = "THE WASTES STIR",
		victoryToast = "THE WASTES GROW COLD - VICTORY!",
		theme = {
			ash = true,
			half = 108,
			stone = Color3.fromRGB(122, 104, 88),
			stoneDark = Color3.fromRGB(70, 58, 50),
			stoneLight = Color3.fromRGB(176, 154, 132),
			fire = Color3.fromRGB(255, 170, 90),
			accent = Color3.fromRGB(232, 196, 130),
			floor = Color3.fromRGB(146, 126, 104),
			seam = Color3.fromRGB(92, 76, 62),
			roof = Color3.fromRGB(120, 82, 60),
			gateGlow = Color3.fromRGB(255, 150, 70),
			spawnPad = Color3.fromRGB(206, 178, 140),
			floorMaterial = Enum.Material.Sandstone,
			wallMaterial = Enum.Material.Sandstone,
			ambient = Color3.fromRGB(120, 100, 84),
			outdoorAmbient = Color3.fromRGB(140, 118, 98),
			brightness = 2.4,
			clockTime = 16.6,
			fogColor = Color3.fromRGB(150, 122, 96),
			bossFog = Color3.fromRGB(120, 70, 40),
			bossAmbient = Color3.fromRGB(130, 96, 72),
			fogStart = 200,
			fogEnd = 620,
			atmosphereDensity = 0.35,
			atmosphereColor = Color3.fromRGB(236, 206, 170),
			atmosphereDecay = Color3.fromRGB(150, 116, 84),
			haze = 1.4,
			bloom = 0.7,
			tint = Color3.fromRGB(255, 244, 226),
		},
	},
	{
		id = "verdant",
		rule = { id = "regrowth", name = "REGROWTH", text = "Enemies slowly heal themselves.", regen = 0.015 },
		name = "The Verdant Ruins",
		desc = "Ten overgrown rooms, ending with the Ancient Treant.",
		requires = "ash",
		bossKind = "AncientTreant",
		bossName = "THE ANCIENT TREANT",
		bossToast = "THE ANCIENT TREANT UNROOTS ITSELF",
		bossGuardToast = "THE GROVE AWAKENS",
		victoryToast = "THE RUINS ARE QUIET - VICTORY!",
		theme = {
			jungle = true,
			half = 106,
			stone = Color3.fromRGB(96, 122, 82),
			stoneDark = Color3.fromRGB(52, 72, 48),
			stoneLight = Color3.fromRGB(150, 176, 128),
			fire = Color3.fromRGB(180, 255, 150),
			accent = Color3.fromRGB(226, 232, 150),
			floor = Color3.fromRGB(86, 108, 70),
			seam = Color3.fromRGB(52, 70, 44),
			roof = Color3.fromRGB(60, 96, 66),
			gateGlow = Color3.fromRGB(140, 255, 160),
			spawnPad = Color3.fromRGB(190, 206, 150),
			floorMaterial = Enum.Material.Grass,
			wallMaterial = Enum.Material.Slate,
			ambient = Color3.fromRGB(84, 108, 76),
			outdoorAmbient = Color3.fromRGB(100, 126, 88),
			brightness = 2.6,
			clockTime = 9.6,
			fogColor = Color3.fromRGB(78, 110, 82),
			bossFog = Color3.fromRGB(50, 84, 54),
			bossAmbient = Color3.fromRGB(78, 106, 70),
			fogStart = 170,
			fogEnd = 540,
			atmosphereDensity = 0.36,
			atmosphereColor = Color3.fromRGB(200, 226, 170),
			atmosphereDecay = Color3.fromRGB(96, 132, 84),
			haze = 1.5,
			bloom = 0.8,
			tint = Color3.fromRGB(240, 255, 224),
		},
	},
	{
		id = "clockwork",
		rule = { id = "pistons", name = "PISTONS", text = "The floor slams on a timer: watch for the warning ring.", hazard = { every = 6, radius = 12, damage = 60, warning = 1.3 } },
		name = "The Clockwork Vault",
		desc = "Ten brass rooms, ending with the Iron Automaton.",
		requires = "verdant",
		bossKind = "IronAutomaton",
		bossName = "THE IRON AUTOMATON",
		bossToast = "THE AUTOMATON WAKES FROM ITS SLUMBER",
		bossGuardToast = "THE VAULT GEARS TURN",
		victoryToast = "THE VAULT WOUND DOWN - VICTORY!",
		theme = {
			clockwork = true,
			half = 92,
			stone = Color3.fromRGB(124, 104, 72),
			stoneDark = Color3.fromRGB(66, 56, 40),
			stoneLight = Color3.fromRGB(186, 158, 106),
			fire = Color3.fromRGB(255, 190, 90),
			accent = Color3.fromRGB(255, 214, 140),
			floor = Color3.fromRGB(78, 66, 50),
			seam = Color3.fromRGB(46, 38, 28),
			roof = Color3.fromRGB(96, 74, 46),
			gateGlow = Color3.fromRGB(255, 180, 80),
			spawnPad = Color3.fromRGB(196, 170, 120),
			floorMaterial = Enum.Material.Metal,
			wallMaterial = Enum.Material.DiamondPlate,
			ambient = Color3.fromRGB(70, 60, 46),
			outdoorAmbient = Color3.fromRGB(84, 72, 54),
			brightness = 1.8,
			clockTime = 12,
			fogColor = Color3.fromRGB(66, 56, 44),
			bossFog = Color3.fromRGB(96, 60, 24),
			bossAmbient = Color3.fromRGB(86, 68, 46),
			fogStart = 120,
			fogEnd = 400,
			atmosphereDensity = 0.4,
			atmosphereColor = Color3.fromRGB(214, 194, 160),
			atmosphereDecay = Color3.fromRGB(84, 68, 46),
			haze = 1.5,
			bloom = 0.9,
			tint = Color3.fromRGB(255, 244, 220),
		},
	},
	{
		id = "void",
		rule = { id = "unstable", name = "UNSTABLE", text = "The rift moves you at random.", warp = { every = 18 } },
		name = "The Void Rift",
		desc = "Ten impossible rooms, ending with the Void Herald.",
		requires = "clockwork",
		bossKind = "VoidHerald",
		bossName = "THE VOID HERALD",
		bossToast = "THE VOID HERALD SPEAKS YOUR NAME",
		bossGuardToast = "THE RIFT OPENS WIDER",
		victoryToast = "THE RIFT CLOSES - VICTORY!",
		theme = {
			void = true,
			half = 110,
			stone = Color3.fromRGB(58, 48, 78),
			stoneDark = Color3.fromRGB(24, 20, 36),
			stoneLight = Color3.fromRGB(100, 84, 132),
			fire = Color3.fromRGB(200, 130, 255),
			accent = Color3.fromRGB(226, 200, 255),
			floor = Color3.fromRGB(36, 30, 52),
			seam = Color3.fromRGB(18, 14, 26),
			roof = Color3.fromRGB(74, 40, 110),
			gateGlow = Color3.fromRGB(190, 110, 255),
			spawnPad = Color3.fromRGB(140, 118, 180),
			floorMaterial = Enum.Material.Slate,
			wallMaterial = Enum.Material.Basalt,
			ambient = Color3.fromRGB(34, 28, 52),
			outdoorAmbient = Color3.fromRGB(44, 36, 66),
			brightness = 0.9,
			clockTime = 0,
			fogColor = Color3.fromRGB(22, 16, 36),
			bossFog = Color3.fromRGB(40, 12, 60),
			bossAmbient = Color3.fromRGB(48, 30, 72),
			fogStart = 90,
			fogEnd = 380,
			atmosphereDensity = 0.55,
			atmosphereColor = Color3.fromRGB(180, 160, 220),
			atmosphereDecay = Color3.fromRGB(40, 30, 60),
			haze = 2.1,
			bloom = 1.1,
			tint = Color3.fromRGB(228, 220, 255),
		},
	},
}
Config.DefaultDungeon = "keep"

function Config.dungeon(id)
	for _, dungeon in ipairs(Config.Dungeons) do
		if dungeon.id == (id or Config.DefaultDungeon) then
			return dungeon
		end
	end
	return Config.Dungeons[1]
end

-- Enemy mix per dungeon: room number + a random roll from 0 to 1 in, an enemy kind out.
local function keepMix(roomNumber, roll)
	if roomNumber <= 1 then
		return "Goblin"
	end
	if roomNumber == 2 then
		if roll < 0.14 then
			return "GoblinShaman"
		end
		if roll < 0.34 then
			return "GoblinWarrior"
		end
		if roll < 0.56 then
			return "Skeleton"
		end
		return "Goblin"
	end
	if roomNumber == 3 then
		if roll < 0.12 then
			return "GoblinBrute"
		end
		if roll < 0.22 then
			return "Orc"
		end
		if roll < 0.36 then
			return "GoblinShaman"
		end
		if roll < 0.52 then
			return "GoblinWarrior"
		end
		if roll < 0.72 then
			return "Skeleton"
		end
		if roll < 0.86 then
			return "Archer"
		end
		return "Goblin"
	end
	if roll < 0.14 then
		return "GoblinBrute"
	end
	if roll < 0.28 then
		return "Orc"
	end
	if roll < 0.4 then
		return "Knight"
	end
	if roll < 0.52 then
		return "GoblinShaman"
	end
	if roll < 0.68 then
		return "GoblinWarrior"
	end
	if roll < 0.82 then
		return "Skeleton"
	end
	if roll < 0.92 then
		return "Archer"
	end
	return "Goblin"
end

local function cryptMix(roomNumber, roll)
	if roomNumber <= 1 then
		if roll < 0.35 then
			return "FrostStalker"
		end
		if roll < 0.7 then
			return "Skeleton"
		end
		return "FrostWraith"
	end
	if roomNumber == 2 then
		if roll < 0.3 then
			return "FrostStalker"
		end
		if roll < 0.55 then
			return "FrostArcher"
		end
		if roll < 0.78 then
			return "Skeleton"
		end
		return "FrostWraith"
	end
	if roomNumber == 3 then
		if roll < 0.2 then
			return "FrostStalker"
		end
		if roll < 0.42 then
			return "FrostArcher"
		end
		if roll < 0.62 then
			return "FrostKnight"
		end
		if roll < 0.72 then
			return "IceGolem"
		end
		return "FrostWraith"
	end
	if roll < 0.12 then
		return "IceGolem"
	end
	if roll < 0.34 then
		return "FrostKnight"
	end
	if roll < 0.56 then
		return "FrostArcher"
	end
	if roll < 0.74 then
		return "FrostWraith"
	end
	return "FrostStalker"
end

local function underworldMix(roomNumber, roll)
	if roomNumber <= 1 then
		if roll < 0.5 then
			return "HellHound"
		end
		return "Skeleton"
	end
	if roomNumber == 2 then
		if roll < 0.3 then
			return "HellHound"
		end
		if roll < 0.52 then
			return "SoulWisp"
		end
		if roll < 0.62 then
			return "GraveChanter"
		end
		if roll < 0.78 then
			return "Skeleton"
		end
		return "BoneLegionnaire"
	end
	if roomNumber == 3 then
		if roll < 0.22 then
			return "HellHound"
		end
		if roll < 0.4 then
			return "SoulWisp"
		end
		if roll < 0.52 then
			return "GraveChanter"
		end
		if roll < 0.68 then
			return "BoneLegionnaire"
		end
		if roll < 0.82 then
			return "Reaper"
		end
		return "Skeleton"
	end
	if roll < 0.15 then
		return "Reaper"
	end
	if roll < 0.33 then
		return "BoneLegionnaire"
	end
	if roll < 0.5 then
		return "SoulWisp"
	end
	if roll < 0.62 then
		return "GraveChanter"
	end
	if roll < 0.74 then
		return "HellHound"
	end
	if roll < 0.88 then
		return "Skeleton"
	end
	return "Reaper"
end

local function stormMix(roomNumber, roll)
	if roomNumber <= 1 then
		if roll < 0.6 then
			return "WindStalker"
		end
		return "Archer"
	end
	if roomNumber == 2 then
		if roll < 0.4 then
			return "WindStalker"
		end
		if roll < 0.65 then
			return "StormHerald"
		end
		if roll < 0.85 then
			return "Archer"
		end
		return "ThunderKnight"
	end
	if roomNumber == 3 then
		if roll < 0.28 then
			return "WindStalker"
		end
		if roll < 0.5 then
			return "StormHerald"
		end
		if roll < 0.7 then
			return "ThunderKnight"
		end
		if roll < 0.85 then
			return "Archer"
		end
		return "Knight"
	end
	if roll < 0.2 then
		return "ThunderKnight"
	end
	if roll < 0.42 then
		return "StormHerald"
	end
	if roll < 0.62 then
		return "WindStalker"
	end
	if roll < 0.78 then
		return "Knight"
	end
	if roll < 0.92 then
		return "Archer"
	end
	return "ThunderKnight"
end

-- The later dungeons share one shape: a fast melee enemy, a ranged or heavy one,
-- and a borrowed filler from an earlier dungeon to keep rooms varied.
local function simpleMix(first, second, filler)
	return function(roomNumber, roll)
		if roomNumber <= 1 then
			if roll < 0.7 then
				return first
			end
			return filler
		end
		if roomNumber == 2 then
			if roll < 0.45 then
				return first
			end
			if roll < 0.65 then
				return second
			end
			return filler
		end
		if roomNumber == 3 then
			if roll < 0.3 then
				return first
			end
			if roll < 0.52 then
				return second
			end
			if roll < 0.8 then
				return filler
			end
			return first
		end
		if roll < 0.38 then
			return first
		end
		if roll < 0.66 then
			return second
		end
		if roll < 0.88 then
			return filler
		end
		return second
	end
end

Config.DungeonMix = {
	keep = keepMix,
	crypt = cryptMix,
	underworld = underworldMix,
	storm = stormMix,
	sunken = simpleMix("DrownedThrall", "TidePriest", "Skeleton"),
	blood = simpleMix("VampireSpawn", "BloodKnight", "Archer"),
	ash = simpleMix("AshRaider", "SandWitch", "Orc"),
	verdant = simpleMix("Thornling", "RootColossus", "GoblinShaman"),
	clockwork = simpleMix("BrassSentry", "PistonBrute", "Knight"),
	void = simpleMix("VoidSpawn", "RiftEye", "Skeleton"),
}

-- Returns the enemy kind a dungeon sends for a given room and roll.
function Config.enemyKind(dungeonId, roomNumber, roll)
	local mix = Config.DungeonMix[dungeonId] or keepMix
	return mix(roomNumber, roll)
end

Config.MaxRooms = 10
Config.LobbyTime = 9
Config.UpgradeTime = 18
Config.EndTime = 9
Config.ReviveTime = 4

-- Crouch (hold S): slower, lower, and silent to anything that hunts by sound.
Config.Crouch = {
	speedMul = 0.45,
	hipDrop = 0.55,
	cameraDrop = 0.8,
}

-- Difficulty modes: chosen in the MAP panel, applies to the whole server. Enemy
-- count, speed and damage scale together, so Nightmare is a different fight, not
-- just bigger numbers on the same fight.
Config.Difficulties = {
	{ id = "normal", name = "NORMAL", speed = 1, damage = 1, count = 1, color = Color3.fromRGB(200, 220, 240) },
	{ id = "hard", name = "HARD", speed = 1.12, damage = 1.3, count = 1.15, color = Color3.fromRGB(255, 200, 110) },
	{ id = "insane", name = "INSANE", speed = 1.25, damage = 1.6, count = 1.35, color = Color3.fromRGB(255, 130, 90) },
	{ id = "nightmare", name = "NIGHTMARE", speed = 1.4, damage = 2.0, count = 1.6, color = Color3.fromRGB(210, 100, 255) },
}
Config.ActiveDifficulty = Config.Difficulties[1]
Config.ActiveRule = nil -- set to the current dungeon's rule by the server

function Config.difficultyFor(id)
	for _, mode in ipairs(Config.Difficulties) do
		if mode.id == id then
			return mode
		end
	end
	return Config.Difficulties[1]
end

-- Retention rewards: a daily login bonus that grows with a streak, and coins for
-- time spent in a session.
Config.Rewards = {
	dailyCoins = 150,
	dailyStreakBonus = 50, -- added per consecutive day
	dailyStreakMax = 7,
	playtime = {
		{ minutes = 5, coins = 75, text = "75 coins" },
		{ minutes = 15, coins = 150, boon = true, text = "150 coins and a free boon" },
		{ minutes = 30, damageBoost = 50, text = "50x damage for your next dungeon" },
		{ minutes = 60, classRoll = 1, text = "a free class roll" },
	},
}

-- Skins: three per sword tier, bought with coins. Purely cosmetic - same stats,
-- different blade colour, glow and metal.
Config.Skins = {
	rusty = {
		{ id = "blood", name = "BLOOD IRON", price = 200, color = Color3.fromRGB(148, 58, 52), glow = Color3.fromRGB(255, 70, 60) },
		{ id = "frost", name = "FROSTBITTEN", price = 250, color = Color3.fromRGB(186, 216, 232), glow = Color3.fromRGB(150, 225, 255) },
		{ id = "obsidian", name = "OBSIDIAN", price = 300, color = Color3.fromRGB(44, 40, 54), glow = Color3.fromRGB(190, 130, 255) },
	},
	silver = {
		{ id = "moon", name = "MOONSTEEL", price = 300, color = Color3.fromRGB(206, 220, 244), glow = Color3.fromRGB(180, 210, 255) },
		{ id = "gilded", name = "GILDED", price = 350, color = Color3.fromRGB(236, 206, 128), glow = Color3.fromRGB(255, 226, 150) },
		{ id = "ember", name = "EMBERFORGED", price = 400, color = Color3.fromRGB(226, 148, 96), glow = Color3.fromRGB(255, 140, 60) },
	},
	diamond = {
		{ id = "glacier", name = "GLACIER", price = 400, color = Color3.fromRGB(198, 240, 255), glow = Color3.fromRGB(140, 230, 255) },
		{ id = "toxic", name = "TOXIC", price = 450, color = Color3.fromRGB(168, 240, 120), glow = Color3.fromRGB(130, 255, 70) },
		{ id = "amethyst", name = "AMETHYST", price = 500, color = Color3.fromRGB(196, 156, 255), glow = Color3.fromRGB(190, 130, 255) },
	},
	radioactive = {
		{ id = "plague", name = "PLAGUE", price = 500, color = Color3.fromRGB(146, 226, 96), glow = Color3.fromRGB(190, 255, 90) },
		{ id = "solar", name = "SOLAR", price = 600, color = Color3.fromRGB(255, 236, 170), glow = Color3.fromRGB(255, 220, 120) },
		{ id = "void", name = "VOID", price = 700, color = Color3.fromRGB(52, 42, 68), glow = Color3.fromRGB(200, 130, 255) },
	},
	godly = {
		{ id = "ashen", name = "ASHEN GOLD", price = 800, color = Color3.fromRGB(238, 214, 150), glow = Color3.fromRGB(255, 226, 150) },
		{ id = "celestial", name = "CELESTIAL", price = 900, color = Color3.fromRGB(250, 252, 255), glow = Color3.fromRGB(210, 240, 255) },
		{ id = "crimson", name = "CRIMSON GOD", price = 1000, color = Color3.fromRGB(226, 96, 96), glow = Color3.fromRGB(255, 90, 80) },
	},
	-- the class weapons get skins too
	bow = {
		{ id = "ember", name = "EMBER BOW", price = 250, color = Color3.fromRGB(226, 130, 70), glow = Color3.fromRGB(255, 150, 60) },
		{ id = "frost", name = "FROST BOW", price = 300, color = Color3.fromRGB(190, 222, 238), glow = Color3.fromRGB(150, 220, 255) },
		{ id = "void", name = "VOID BOW", price = 350, color = Color3.fromRGB(62, 50, 80), glow = Color3.fromRGB(200, 130, 255) },
	},
	staff = {
		{ id = "ember", name = "EMBER STAFF", price = 250, color = Color3.fromRGB(226, 140, 80), glow = Color3.fromRGB(255, 140, 60) },
		{ id = "glacier", name = "GLACIER STAFF", price = 300, color = Color3.fromRGB(190, 228, 248), glow = Color3.fromRGB(140, 225, 255) },
		{ id = "toxic", name = "TOXIC STAFF", price = 350, color = Color3.fromRGB(150, 226, 120), glow = Color3.fromRGB(120, 255, 90) },
	},
	rifle = {
		{ id = "desert", name = "DESERT RIFLE", price = 250, color = Color3.fromRGB(186, 160, 116), glow = Color3.fromRGB(255, 190, 90) },
		{ id = "arctic", name = "ARCTIC RIFLE", price = 300, color = Color3.fromRGB(196, 214, 232), glow = Color3.fromRGB(150, 210, 255) },
		{ id = "obsidian", name = "OBSIDIAN RIFLE", price = 350, color = Color3.fromRGB(48, 44, 56), glow = Color3.fromRGB(190, 130, 255) },
	},
	scythe = {
		{ id = "blood", name = "BLOOD REAPER", price = 250, color = Color3.fromRGB(196, 62, 66), glow = Color3.fromRGB(255, 70, 80) },
		{ id = "soul", name = "SOUL REAPER", price = 300, color = Color3.fromRGB(150, 255, 200), glow = Color3.fromRGB(120, 255, 170) },
		{ id = "void", name = "VOID REAPER", price = 350, color = Color3.fromRGB(56, 46, 74), glow = Color3.fromRGB(200, 130, 255) },
	},
}

-- Everything that can be skinned, in panel order: five swords, then the class weapons.
Config.SkinTiers = {
	{ id = "rusty", name = "Rusty Sword" },
	{ id = "silver", name = "Silver Sword" },
	{ id = "diamond", name = "Diamond Sword" },
	{ id = "radioactive", name = "Radioactive Sword" },
	{ id = "godly", name = "Godly Sword" },
	{ id = "bow", name = "Bow" },
	{ id = "staff", name = "Staff" },
	{ id = "rifle", name = "Rifle" },
	{ id = "scythe", name = "Scythe" },
}

function Config.skinsFor(swordId)
	return Config.Skins[swordId] or {}
end

-- Rolling for a skin, the same shape as the class chest: pay, get a random one,
-- duplicates pay a little back.
Config.SkinRoll = {
	cost = 50,
	refund = 20,
}

function Config.skinFor(swordId, skinId)
	for _, skin in ipairs(Config.skinsFor(swordId)) do
		if skin.id == skinId then
			return skin
		end
	end
	return nil
end

-- The Abyss: endless mode. After the boss room the gate keeps opening, rooms get
-- harder forever, and a death ends the run instead of restarting the room. The
-- floor you reached is saved and ranked.
Config.Endless = {
	enabled = true,
	roomsPerBoss = 5, -- every 5th abyss room is a boss again
	coinsPerFloor = 25, -- monster coins for clearing one abyss room
}

-- Titles: a visible ladder of "how far have you been". The highest unlocked one
-- is worn automatically - above your head and in the HUD. `rank` decides which is
-- better; `floor` = abyss floor needed, `clear` = dungeon id that unlocks it.
Config.Titles = {
	{ id = "rookie", name = "ROOKIE", rank = 0, color = Color3.fromRGB(200, 200, 200) },
	{ id = "delver", name = "DELVER", rank = 1, floor = 3, color = Color3.fromRGB(150, 220, 255) },
	{ id = "keep", name = "KEEP BREAKER", rank = 2, clear = "keep", color = Color3.fromRGB(235, 190, 110) },
	{ id = "crypt", name = "CRYPT BREAKER", rank = 3, clear = "crypt", color = Color3.fromRGB(160, 220, 255) },
	{ id = "deathless", name = "DEATHLESS", rank = 4, clear = "underworld", color = Color3.fromRGB(150, 255, 200) },
	{ id = "storm", name = "STORM BREAKER", rank = 5, clear = "storm", color = Color3.fromRGB(170, 220, 255) },
	{ id = "tide", name = "TIDEBREAKER", rank = 6, clear = "sunken", color = Color3.fromRGB(120, 235, 215) },
	{ id = "crimson", name = "CRIMSON", rank = 7, clear = "blood", color = Color3.fromRGB(230, 70, 80) },
	{ id = "ashen", name = "ASHEN", rank = 8, clear = "ash", color = Color3.fromRGB(255, 180, 110) },
	{ id = "verdant", name = "VERDANT", rank = 9, clear = "verdant", color = Color3.fromRGB(160, 240, 140) },
	{ id = "clockwork", name = "CLOCKWATCHER", rank = 10, clear = "clockwork", color = Color3.fromRGB(255, 210, 140) },
	{ id = "voidwalker", name = "VOIDWALKER", rank = 11, clear = "void", color = Color3.fromRGB(210, 160, 255) },
	{ id = "walker", name = "ABYSS WALKER", rank = 12, floor = 8, color = Color3.fromRGB(190, 150, 255) },
	{ id = "unbroken", name = "UNBROKEN", rank = 13, floor = 15, color = Color3.fromRGB(255, 140, 90) },
	{ id = "godly", name = "RUST TO GODLY", rank = 14, floor = 25, color = Color3.fromRGB(255, 215, 90) },
	-- grind titles: 100 clears of a dungeon. Harder than most of the floor ladder,
	-- so they sit at the top of it.
	{ id = "odyssey", name = "THE ODYSSEY", rank = 15, clears = { id = "keep", times = 100 }, color = Color3.fromRGB(255, 200, 120) },
	{ id = "frostgiant", name = "FROST GIANT", rank = 16, clears = { id = "crypt", times = 100 }, color = Color3.fromRGB(150, 230, 255) },
	-- secret: find the key hidden in the lobby, open the castle gate, escape.
	{ id = "matrix", name = "THE MATRIX", rank = 17, item = "matrix", color = Color3.fromRGB(130, 255, 160) },
}

-- The secret behind the lobby notice board: a hidden key and the castle gate.
-- The reward is only handed out during the launch window - after that the gate
-- still opens, but there is nothing behind it any more.
Config.Secret = {
	keyCoins = 1000,
	-- Set this to the day you publish. os.time uses UTC.
	release = os.time({ year = 2026, month = 12, day = 11, hour = 0, min = 0, sec = 0 }),
	days = 30,
}

function Config.secretOpen()
	local secret = Config.Secret
	if not secret then
		return false
	end
	return os.time() < (secret.release or 0) + (secret.days or 30) * 86400
end

-- Combat feel: numbers you can read, hits that push, attacks you can see coming.
Config.Combat = {
	critChance = 0.12, -- base chance for a player hit to crit
	critMultiplier = 1.8,
	knockbackBase = 1.4, -- studs pushed per hit
	knockbackPerDamage = 0.015, -- extra push per point of damage
	knockbackMax = 6,
	telegraphTime = 0.3, -- how long a heavy enemy winds up before it lands
	burn = { dps = 0.012, seconds = 3 }, -- fraction of max HP per second
	chill = { slow = 0.65, seconds = 3 },
	shock = { damage = 1.35, seconds = 2.5 }, -- void: takes more damage while marked
}

-- Enemy damage is a flat number per kind, so the abyss needs its own multiplier on
-- top of the normal curve: +9% damage per floor past the boss.
function Config.enemyDamageScale(room)
	room = room or 1
	if room <= Config.MaxRooms then
		return 1
	end
	return 1 + 0.09 * (room - Config.MaxRooms)
end

--[[ PASSES - the only numbers you paste after creating them on roblox.com

	Creator Dashboard -> your experience -> Monetization -> Passes -> Create a Pass.

	Pass name        Price    Config field            Grants
	Godly Bundle     300      GodlyGamePassID         Godly Sword, +600 max HP, Angelic class
	Angelic          500      GamePassClassID         Angelic class on its own
	2x Money         150      CoinPassID              double monster coins
	2x Damage        200      DamagePassID            double damage

	Leave a field at 0 and that pass simply is not sold: the button answers
	"not on sale yet" instead of failing silently. Nothing crashes.
]]
-- Put the id of your "Godly Bundle" game pass here (README explains how to make one).
-- While the id is 0 the in-game GODLY button explains that the pass is not published yet.
Config.GodlyGamePassID = 2116352103
Config.GodlyPassName = "Godly Bundle"
Config.GodlyPassPrice = 300 -- Robux. Recorded here for the button label; Roblox charges the real price.

-- Game-pass class: Angelic. 0 = pass not created yet. While the id is 0 and the
-- testing flag below is true, every player gets the class so it can be tried.
Config.GamePassClassID = 0
Config.GamePassClassPrice = 500 -- Robux. Set when you create the pass; recorded here for reference.
Config.GamePassClassFreeForTesting = true

-- Testing switch: set this to true to hand the Godly Sword to everyone (before you
-- have a game pass id), or leave false to keep it exclusive to pass owners.
Config.GodlyFreeForTesting = false

-- Two smaller boosts sold next to the Godly Bundle. Same rules: create the pass on
-- Roblox, paste its id here, and it works. 0 means "not on sale yet".
Config.CoinPassID = 2116460115
Config.CoinPassName = "2x Money"
Config.CoinPassPrice = 150
Config.CoinPassFreeForTesting = false

Config.DamagePassID = 2117852219
Config.DamagePassName = "2x Damage"
Config.DamagePassPrice = 200
Config.DamagePassFreeForTesting = false

-- player
Config.PlayerMaxHP = 1000 -- base health, before class bonuses and boons
Config.PlayerWalkSpeed = 20
Config.PlayerJumpPower = 52

-- Soldier rifle: rounds per magazine, and how long a reload takes (seconds).
Config.SoldierMagSize = 30
Config.SoldierReloadTime = 1.7

-- Sound effects. Roblox only plays audio that was uploaded (and, since 2022, only audio whose
-- owner allowed it), so a place file cannot ship its own sounds. The rbxasset:// entries below
-- are files that already live in the Roblox client, which is why they work with no upload.
-- To use a real sound: Creator Store -> find a free effect -> copy its id -> paste it here.
-- Leave id as "" to keep an event silent.
-- Secret code: typed in game (press ; in the HUD), it unlocks every class on that account.
-- This source is public, so treat it as a tester code, not a secret. Set to "" to disable.
Config.SecretCode = "K33P-0F-TH3-D34D"
Config.SoundEnabled = true
Config.Sounds = {
	-- The swing/hit/hurt sounds below are Roblox's own bundled sword sounds
	-- (the ones the classic Sword tool used). They ship inside the client, so they
	-- need no upload and no permission - which is why combat can make noise today.
	swing     = { id = "rbxasset://sounds/swordslash.wav", volume = 0.42, pitch = 1, jitter = 0.18 },
	hit       = { id = "rbxasset://sounds/swordlunge.wav", volume = 0.5, pitch = 1.05, jitter = 0.22 },
	enemyDie  = { id = "rbxasset://sounds/uuhhh.mp3", volume = 0.45, pitch = 1.12, jitter = 0.25 },
	hurt      = { id = "rbxasset://sounds/uuhhh.mp3", volume = 0.6, pitch = 1.28, jitter = 0.1 },
	coin      = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.35, pitch = 1.3 },
	reload    = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.45, pitch = 0.55 },
	purchase  = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.40, pitch = 0.9 },
	ui        = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.22, pitch = 1.7 },
	boss      = { id = "rbxasset://sounds/bass.wav", volume = 1, pitch = 0.42, jitter = 0.02 },
	victory   = { id = "rbxasset://sounds/bass.wav", volume = 0.5, pitch = 1 },
	defeat    = { id = "rbxasset://sounds/bass.wav", volume = 0.85, pitch = 0.35 },
}

-- Theme music. There is no bundled music track in the Roblox client, but there IS a short bass
-- note, and a note played back at different speeds is a different pitch - so this is a small
-- sequencer: one plucked bass note, pitched to a scale, looped at a tempo. It reads as a low
-- medieval pulse rather than a tune, which suits a dungeon with no uploaded audio.
-- To use a real track: put its asset id in `track` and it plays instead of the sequencer.
Config.Music = {
	enabled = true,
	volume = 0.14,
	soundId = "rbxasset://sounds/bass.wav",
	track = "", -- fill with a real music asset id to replace the sequencer entirely
	rootPitch = 0.5, -- 0.5 = an octave down; raise to 0.7 for something brighter
	bpm = 64,
	-- semitone offsets from the root; nil is a rest. D minor, because of course it is.
	pattern = { 0, nil, 0, 3, 0, nil, 5, 3, 0, nil, 0, 7, 5, 3, 2, nil },
	bossBpm = 88,
	bossPattern = { 0, 0, 0, 12, 0, 0, 10, 0, 0, 0, 0, 12, 7, 5, 3, 2 },
}
Config.PlayerDoubleJumpPower = 58
Config.HealBetweenRooms = 600 -- scaled with the 1000 base health

-- Every hit a monster lands on you is scaled by this. 1 = exactly the numbers in
-- the enemy list above. At the 1000 HP base, 1.3 lands close to the old 500 HP
-- feel: the numbers hit harder, but you have twice the bar.
Config.EnemyDamageMultiplier = 1.3

-- The armor shop was removed. Health is just the flat base above, plus a class
-- bonus, plus boon cards. The Godly Bundle still has to be worth 300 Robux, so
-- owning it adds this much max health on every run.
Config.GodlyBonusHP = 600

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
-- Where players wait between runs (a separate hall, built by World.buildLobby).
Config.LobbySpawn = Vector3.new(0, 5, 414)

function Config.roomEnemyCount(room)
	-- Was 6 + 2 per room up to 20. Reports said that was a bit too hard, so the
	-- curve is gentler: room 1 is 6 monsters instead of 8, the cap is 18 not 20.
	return math.min(5 + math.floor(room * 1.5), 18)
end

function Config.enemyHPGrowth(room)
	return 1 + 0.26 * (room - 1)
end

function Config.swordForTier(tier)
	local index = math.clamp(tier or 1, 1, #Config.Swords)
	return Config.Swords[index]
end

return Config

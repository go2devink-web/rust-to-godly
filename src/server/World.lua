-- Builds the medieval keep courtyard: stone floor, walls, corner towers,
-- four gates where enemies come from, torches, pillars and a central dais.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local World = {}

local STONE = Color3.fromRGB(108, 104, 96)
local STONE_DARK = Color3.fromRGB(62, 59, 55)
local STONE_LIGHT = Color3.fromRGB(140, 135, 125)
local GOLD = Color3.fromRGB(232, 190, 96)
local FIRE = Color3.fromRGB(255, 150, 60)

local torches = {}
local gateLights = {}
local arena = nil
local bossMode = false

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = true
	p.CanQuery = true
	p.Material = Enum.Material.Slate
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		p[key] = value
	end
	return p
end

local function setupLighting()
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)

	Lighting.Ambient = Color3.fromRGB(70, 62, 66)
	Lighting.OutdoorAmbient = Color3.fromRGB(86, 76, 84)
	Lighting.Brightness = 2
	Lighting.ClockTime = 17.4
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35
	Lighting.FogColor = Color3.fromRGB(70, 58, 62)
	Lighting.FogEnd = 620
	Lighting.FogStart = 180
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.ExposureCompensation = 0.1

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
	end
	atmosphere.Density = 0.32
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(199, 190, 178)
	atmosphere.Decay = Color3.fromRGB(104, 110, 124)
	atmosphere.Glare = 0.25
	atmosphere.Haze = 1.4
	atmosphere.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
	end
	bloom.Intensity = 0.75
	bloom.Size = 26
	bloom.Threshold = 0.9
	bloom.Parent = Lighting

	local color = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	if not color then
		color = Instance.new("ColorCorrectionEffect")
	end
	color.Brightness = 0.02
	color.Contrast = 0.12
	color.Saturation = 0.08
	color.TintColor = Color3.fromRGB(255, 246, 232)
	color.Parent = Lighting

	bossMode = false
end

local function buildFloor(folder)
	local ground = newPart({
		Name = "Courtyard",
		Size = Vector3.new(184, 4, 184),
		Position = Vector3.new(0, -2, 0),
		Color = Color3.fromRGB(92, 88, 82),
		Material = Enum.Material.Slate,
	})
	ground.Parent = folder

	for i = -80, 80, 20 do
		local lineA = newPart({
			Name = "Seam",
			Size = Vector3.new(184, 0.1, 0.5),
			Position = Vector3.new(0, 0.05, i),
			Color = STONE_DARK,
			Material = Enum.Material.Slate,
			CanCollide = false,
			CanQuery = false,
		})
		lineA.Parent = folder
		local lineB = newPart({
			Name = "Seam",
			Size = Vector3.new(0.5, 0.1, 184),
			Position = Vector3.new(i, 0.05, 0),
			Color = STONE_DARK,
			Material = Enum.Material.Slate,
			CanCollide = false,
			CanQuery = false,
		})
		lineB.Parent = folder
	end
end

local function buildWalls(folder)
	local half = 90
	for _, side in ipairs({ -1, 1 }) do
		local wallX = newPart({
			Name = "Wall",
			Size = Vector3.new(184, 24, 6),
			Position = Vector3.new(0, 12, half * side),
			Color = STONE,
			Material = Enum.Material.Brick,
		})
		wallX.Parent = folder

		local wallZ = newPart({
			Name = "Wall",
			Size = Vector3.new(6, 24, 184),
			Position = Vector3.new(half * side, 12, 0),
			Color = STONE,
			Material = Enum.Material.Brick,
		})
		wallZ.Parent = folder

		for i = -80, 80, 16 do
			local merlonA = newPart({
				Name = "Merlon",
				Size = Vector3.new(8, 4, 6),
				Position = Vector3.new(i, 26, half * side),
				Color = STONE_LIGHT,
				Material = Enum.Material.Brick,
			})
			merlonA.Parent = folder

			local merlonB = newPart({
				Name = "Merlon",
				Size = Vector3.new(6, 4, 8),
				Position = Vector3.new(half * side, 26, i),
				Color = STONE_LIGHT,
				Material = Enum.Material.Brick,
			})
			merlonB.Parent = folder
		end
	end
end

local function buildCornerTowers(folder)
	for _, x in ipairs({ -84, 84 }) do
		for _, z in ipairs({ -84, 84 }) do
			local tower = newPart({
				Name = "Tower",
				Size = Vector3.new(40, 16, 16),
				CFrame = CFrame.new(x, 20, z) * CFrame.Angles(0, 0, math.rad(90)),
				Shape = Enum.PartType.Cylinder,
				Color = STONE,
				Material = Enum.Material.Brick,
			})
			tower.Parent = folder

			local roof = newPart({
				Name = "TowerRoof",
				Size = Vector3.new(4, 20, 20),
				CFrame = CFrame.new(x, 42, z) * CFrame.Angles(0, 0, math.rad(90)),
				Shape = Enum.PartType.Cylinder,
				Color = Color3.fromRGB(92, 52, 58),
				Material = Enum.Material.Metal,
			})
			roof.Parent = folder
		end
	end
end

local function buildGates(folder)
	local half = 86
	for _, spawn in ipairs(Config.EnemySpawnPoints) do
		local onZ = math.abs(spawn.Z) > math.abs(spawn.X)
		local x, z = spawn.X, spawn.Z
		if onZ then
			z = (z > 0) and half or -half
		else
			x = (x > 0) and half or -half
		end

		local arch = newPart({
			Name = "Gate",
			Size = onZ and Vector3.new(26, 18, 8) or Vector3.new(8, 18, 26),
			Position = Vector3.new(x, 9, z),
			Color = Color3.fromRGB(38, 34, 34),
			Material = Enum.Material.Metal,
			Transparency = 0.15,
			CanCollide = false,
		})
		arch.Parent = folder

		local glow = newPart({
			Name = "GateGlow",
			Size = onZ and Vector3.new(15, 11, 1) or Vector3.new(1, 11, 15),
			Position = Vector3.new(x * 0.96, 6.5, z * 0.96),
			Color = Color3.fromRGB(255, 90, 90),
			Material = Enum.Material.Neon,
			Transparency = 0.45,
			CanCollide = false,
			CanQuery = false,
		})
		glow.Parent = folder

		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 90, 90)
		light.Range = 40
		light.Brightness = 2
		light.Parent = glow

		gateLights[#gateLights + 1] = { part = glow, light = light }
	end
end

local function buildTorches(folder)
	local spots = {
		Vector3.new(-70, 12, 54),
		Vector3.new(70, 12, 54),
		Vector3.new(-70, 12, -54),
		Vector3.new(70, 12, -54),
		Vector3.new(54, 12, -70),
		Vector3.new(-54, 12, -70),
		Vector3.new(54, 12, 70),
		Vector3.new(-54, 12, 70),
	}
	for _, spot in ipairs(spots) do
		local bracket = newPart({
			Name = "Torch",
			Size = Vector3.new(1, 3, 1),
			Position = spot,
			Color = Color3.fromRGB(50, 42, 34),
			Material = Enum.Material.Wood,
		})
		bracket.Parent = folder

		local flame = newPart({
			Name = "Flame",
			Size = Vector3.new(1.8, 2.6, 1.8),
			Position = spot + Vector3.new(0, 2.4, 0),
			Color = FIRE,
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
			Transparency = 0.15,
		})
		flame.Parent = folder

		local light = Instance.new("PointLight")
		light.Color = FIRE
		light.Range = 34
		light.Brightness = 2.4
		light.Shadows = true
		light.Parent = flame

		torches[#torches + 1] = { light = light, seed = spot.X + spot.Z }
	end
end

local function buildDais(folder)
	local dais = newPart({
		Name = "Dais",
		Size = Vector3.new(0.4, 34, 34),
		CFrame = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Shape = Enum.PartType.Cylinder,
		Color = STONE_LIGHT,
		Material = Enum.Material.Cobblestone,
		CanCollide = false,
	})
	dais.Parent = folder

	local brazier = newPart({
		Name = "Brazier",
		Size = Vector3.new(4, 3, 4),
		Position = Vector3.new(0, 2, 0),
		Color = Color3.fromRGB(40, 36, 32),
		Material = Enum.Material.Metal,
	})
	brazier.Parent = folder

	local fire = newPart({
		Name = "BrazierFire",
		Size = Vector3.new(3.4, 4.2, 3.4),
		Position = Vector3.new(0, 5, 0),
		Color = GOLD,
		Material = Enum.Material.Neon,
		CanCollide = false,
		CanQuery = false,
		Transparency = 0.2,
	})
	fire.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 70
	light.Brightness = 3
	light.Shadows = true
	light.Parent = fire

	for _, spot in ipairs({
		Vector3.new(-34, 0, -34),
		Vector3.new(34, 0, -34),
		Vector3.new(-34, 0, 34),
		Vector3.new(34, 0, 34),
	}) do
		local pillar = newPart({
			Name = "Pillar",
			Size = Vector3.new(8, 22, 8),
			Position = spot + Vector3.new(0, 11, 0),
			Color = STONE,
			Material = Enum.Material.Brick,
		})
		pillar.Parent = folder

		local cap = newPart({
			Name = "PillarCap",
			Size = Vector3.new(11, 1.6, 11),
			Position = spot + Vector3.new(0, 22.6, 0),
			Color = STONE_LIGHT,
			Material = Enum.Material.Brick,
		})
		cap.Parent = folder
	end
end

local function buildSpawnPad(folder)
	local pad = newPart({
		Name = "SpawnPad",
		Size = Vector3.new(28, 1, 28),
		Position = Vector3.new(0, 0.5, 58),
		Color = Color3.fromRGB(196, 168, 110),
		Material = Enum.Material.Cobblestone,
	})
	pad.Parent = folder

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(12, 0.8, 12)
	spawn.Position = Vector3.new(0, 1.2, 58)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 0.4
	spawn.Material = Enum.Material.Neon
	spawn.Color = GOLD
	spawn.Parent = folder
end

local function buildChest(folder)
	local base = newPart({
		Name = "ChestBase",
		Size = Vector3.new(4, 2.2, 3),
		Position = Vector3.new(18, 1.5, 66),
		Color = Color3.fromRGB(92, 64, 42),
		Material = Enum.Material.Wood,
	})
	base.Parent = folder

	local lid = newPart({
		Name = "ChestLid",
		Size = Vector3.new(4.2, 0.9, 3.2),
		Position = Vector3.new(18, 3.05, 66),
		Color = Color3.fromRGB(104, 72, 46),
		Material = Enum.Material.Wood,
	})
	lid.Parent = folder

	for _, offset in ipairs({ -0.9, 0.9 }) do
		local band = newPart({
			Name = "ChestBand",
			Size = Vector3.new(0.25, 2.3, 3.15),
			Position = Vector3.new(18 + offset, 1.65, 66),
			Color = Color3.fromRGB(232, 190, 96),
			Material = Enum.Material.Metal,
		})
		band.Parent = folder
	end

	local lock = newPart({
		Name = "ChestLock",
		Size = Vector3.new(0.9, 0.9, 0.3),
		Position = Vector3.new(18, 2.3, 64.45),
		Color = Color3.fromRGB(255, 215, 120),
		Material = Enum.Material.Neon,
		Transparency = 0.15,
	})
	lock.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 215, 120)
	light.Range = 26
	light.Brightness = 1.8
	light.Parent = lock

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = "Class Chest"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = base

	return prompt
end

function World.build()
	local preview = workspace:FindFirstChild("ArenaPreview")
	if preview then
		preview:Destroy()
	end
	if arena then
		arena:Destroy()
	end
	torches = {}
	gateLights = {}

	arena = Instance.new("Folder")
	arena.Name = "Keep"
	arena.Parent = workspace

	setupLighting()
	buildFloor(arena)
	buildWalls(arena)
	buildCornerTowers(arena)
	buildGates(arena)
	buildTorches(arena)
	buildDais(arena)
	buildSpawnPad(arena)
	local chestPrompt = buildChest(arena)

	return {
		folder = arena,
		chestPrompt = chestPrompt,
		spawnCFrame = CFrame.new(Config.PlayerSpawn),
	}
end

function World.setRoom(room)
	for _, gate in ipairs(gateLights) do
		if gate.part and gate.part.Parent then
			if room >= Config.MaxRooms then
				gate.part.Color = Color3.fromRGB(255, 60, 60)
			else
				gate.part.Color = Color3.fromRGB(255, 150, 90)
			end
		end
	end
end

function World.setBossMode(on)
	bossMode = on
	if on then
		Lighting.FogColor = Color3.fromRGB(70, 30, 34)
		Lighting.Ambient = Color3.fromRGB(80, 50, 50)
	else
		Lighting.FogColor = Color3.fromRGB(70, 58, 62)
		Lighting.Ambient = Color3.fromRGB(70, 62, 66)
	end
end

function World.update(dt)
	local t = os.clock()
	for _, torch in ipairs(torches) do
		if torch.light and torch.light.Parent then
			local flicker = math.noise(t * 6, torch.seed)
			torch.light.Brightness = 2.2 + flicker * 0.6
		end
	end
	if bossMode then
		local pulse = 0.5 + 0.5 * math.sin(t * 3)
		for _, gate in ipairs(gateLights) do
			if gate.light and gate.light.Parent then
				gate.light.Brightness = 1.6 + pulse * 1.4
			end
		end
	end
end

return World

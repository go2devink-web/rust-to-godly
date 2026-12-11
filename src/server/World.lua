-- Builds the medieval keep courtyard: stone floor, walls, corner towers,
-- four gates where enemies come from, torches, pillars and a central dais.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))

local World = {}

-- These are filled in from the active dungeon's theme by applyTheme().
local STONE = Color3.fromRGB(108, 104, 96)
local STONE_DARK = Color3.fromRGB(62, 59, 55)
local STONE_LIGHT = Color3.fromRGB(140, 135, 125)
local GOLD = Color3.fromRGB(232, 190, 96)
local FIRE = Color3.fromRGB(255, 150, 60)
local FLOOR_COLOR = Color3.fromRGB(92, 88, 82)
local ROOF_COLOR = Color3.fromRGB(92, 52, 58)
local GATE_GLOW_COLOR = Color3.fromRGB(255, 90, 90)
local SPAWN_PAD_COLOR = Color3.fromRGB(196, 168, 110)
local FLOOR_MATERIAL = Enum.Material.Slate
local WALL_MATERIAL = Enum.Material.Brick
-- half-width of the arena floor. Dungeons can override it through theme.half.
local HALF = 90

local torches = {}
local souls = {}
local arcs = {}
local gateLights = {}
local arena = nil
local bossMode = false
local theme = nil
local dungeonId = nil
local lobbySecrets = nil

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

local function applyTheme(dungeon)
	theme = dungeon.theme or Config.dungeon("keep").theme
	STONE = theme.stone
	STONE_DARK = theme.stoneDark
	STONE_LIGHT = theme.stoneLight
	GOLD = theme.accent
	FIRE = theme.fire
	FLOOR_COLOR = theme.floor
	ROOF_COLOR = theme.roof
	GATE_GLOW_COLOR = theme.gateGlow
	SPAWN_PAD_COLOR = theme.spawnPad
	FLOOR_MATERIAL = theme.floorMaterial or Enum.Material.Slate
	WALL_MATERIAL = theme.wallMaterial or Enum.Material.Brick
	HALF = theme.half or 90
end

local function setupLighting()
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)

	Lighting.Ambient = theme.ambient
	Lighting.OutdoorAmbient = theme.outdoorAmbient
	Lighting.Brightness = theme.brightness or 2
	Lighting.ClockTime = theme.clockTime or 17.4
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.35
	Lighting.FogColor = theme.fogColor
	Lighting.FogEnd = theme.fogEnd or 620
	Lighting.FogStart = theme.fogStart or 180
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.ExposureCompensation = 0.1

	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	if not atmosphere then
		atmosphere = Instance.new("Atmosphere")
	end
	atmosphere.Density = theme.atmosphereDensity or 0.32
	atmosphere.Offset = 0.15
	atmosphere.Color = theme.atmosphereColor
	atmosphere.Decay = theme.atmosphereDecay
	atmosphere.Glare = 0.25
	atmosphere.Haze = theme.haze or 1.4
	atmosphere.Parent = Lighting

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
	end
	bloom.Intensity = theme.bloom or 0.75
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
	color.TintColor = theme.tint or Color3.fromRGB(255, 246, 232)
	color.Parent = Lighting

	bossMode = false
end

local function buildFloor(folder)
	local ground = newPart({
		Name = "Courtyard",
		Size = Vector3.new(HALF * 2 + 4, 4, HALF * 2 + 4),
		Position = Vector3.new(0, -2, 0),
		Color = FLOOR_COLOR,
		Material = FLOOR_MATERIAL,
	})
	ground.Parent = folder

	for i = -(HALF - 10), HALF - 10, 20 do
		local lineA = newPart({
			Name = "Seam",
			Size = Vector3.new(HALF * 2 + 4, 0.1, 0.5),
			Position = Vector3.new(0, 0.05, i),
			Color = STONE_DARK,
			Material = Enum.Material.Slate,
			CanCollide = false,
			CanQuery = false,
		})
		lineA.Parent = folder
		local lineB = newPart({
			Name = "Seam",
			Size = Vector3.new(0.5, 0.1, HALF * 2 + 4),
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
	local half = HALF
	for _, side in ipairs({ -1, 1 }) do
		local wallX = newPart({
			Name = "Wall",
			Size = Vector3.new(HALF * 2 + 4, 24, 6),
			Position = Vector3.new(0, 12, half * side),
			Color = STONE,
			Material = WALL_MATERIAL,
		})
		wallX.Parent = folder

		local wallZ = newPart({
			Name = "Wall",
			Size = Vector3.new(6, 24, HALF * 2 + 4),
			Position = Vector3.new(half * side, 12, 0),
			Color = STONE,
			Material = WALL_MATERIAL,
		})
		wallZ.Parent = folder

		for i = -(HALF - 10), HALF - 10, 16 do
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
	for _, x in ipairs({ -(HALF - 6), HALF - 6 }) do
		for _, z in ipairs({ -(HALF - 6), HALF - 6 }) do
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
				Color = ROOF_COLOR,
				Material = Enum.Material.Metal,
			})
			roof.Parent = folder
		end
	end
end

local function buildGates(folder)
	local half = HALF - 4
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
			Color = GATE_GLOW_COLOR,
			Material = Enum.Material.Neon,
			Transparency = 0.45,
			CanCollide = false,
			CanQuery = false,
		})
		glow.Parent = folder

		local light = Instance.new("PointLight")
		light.Color = GATE_GLOW_COLOR
		light.Range = 40
		light.Brightness = 2
		light.Parent = glow

		gateLights[#gateLights + 1] = { part = glow, light = light }
	end
end

local function buildTorches(folder)
	local reach = HALF / 90
	local spots = {
		Vector3.new(-70 * reach, 12, 54 * reach),
		Vector3.new(70 * reach, 12, 54 * reach),
		Vector3.new(-70 * reach, 12, -54 * reach),
		Vector3.new(70 * reach, 12, -54 * reach),
		Vector3.new(54 * reach, 12, -70 * reach),
		Vector3.new(-54 * reach, 12, -70 * reach),
		Vector3.new(54 * reach, 12, 70 * reach),
		Vector3.new(-54 * reach, 12, 70 * reach),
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

	if theme.ice then
		-- the crypt's centrepiece is a frozen well with a floating crystal, not a brazier
		local ring = newPart({
			Name = "WellRing",
			Size = Vector3.new(13, 2.2, 13),
			Position = Vector3.new(0, 1.1, 0),
			Color = STONE_DARK,
			Material = Enum.Material.Ice,
		})
		ring.Parent = folder

		local inner = newPart({
			Name = "WellGlow",
			Size = Vector3.new(10, 0.5, 10),
			Position = Vector3.new(0, 2.1, 0),
			Color = GOLD,
			Material = Enum.Material.Neon,
			Transparency = 0.35,
			CanCollide = false,
		})
		inner.Parent = folder

		local core = newPart({
			Name = "WellCrystal",
			Size = Vector3.new(3.4, 12, 3.4),
			CFrame = CFrame.new(0, 8, 0) * CFrame.Angles(0, math.rad(18), math.rad(4)),
			Color = GOLD,
			Material = Enum.Material.Neon,
			Transparency = 0.12,
			CanCollide = false,
			CanQuery = false,
		})
		core.Parent = folder

		local light = Instance.new("PointLight")
		light.Color = FIRE
		light.Range = 90
		light.Brightness = 3
		light.Shadows = true
		light.Parent = core

		for i = 1, 5 do
			local a = (i / 5) * math.pi * 2
			local shard = newPart({
				Name = "WellShard",
				Size = Vector3.new(1.4, 5.5 - i * 0.5, 1.4),
				CFrame = CFrame.new(math.cos(a) * 4.4, 3.6, math.sin(a) * 4.4)
					* CFrame.Angles(0, 0, math.rad(math.cos(a) * 14)),
				Color = GOLD,
				Material = Enum.Material.Ice,
				Transparency = 0.2,
			})
			shard.Parent = folder
		end
		return
	end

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
		Color = SPAWN_PAD_COLOR,
		Material = Enum.Material.Cobblestone,
	})
	pad.Parent = folder
	-- No SpawnLocation here on purpose: respawns belong in the lobby, not mid-dungeon.
end

-- A separate waiting hall, far from the arena. Players sit in here between runs
-- instead of standing in the dungeon they are about to fight in.
local LOBBY_ORIGIN = Vector3.new(0, 0, 400)

function World.lobbySpawn()
	return CFrame.new(LOBBY_ORIGIN + Vector3.new(0, 4, 18))
end

function World.buildLobby()
	local old = workspace:FindFirstChild("Lobby")
	if old then
		old:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = workspace

	local stone = Color3.fromRGB(112, 108, 100)
	local dark = Color3.fromRGB(66, 63, 58)
	local light = Color3.fromRGB(146, 141, 130)
	local gold = Color3.fromRGB(232, 190, 96)
	local fire = Color3.fromRGB(255, 150, 60)

	local function part(name, size, position, color, material, collide)
		local p = newPart({
			Name = name,
			Size = size,
			Position = position,
			Color = color,
			Material = material or Enum.Material.Slate,
			CanCollide = collide ~= false,
		})
		p.Parent = folder
		return p
	end

	local half = 34
	part("LobbyFloor", Vector3.new(half * 2, 4, half * 2), LOBBY_ORIGIN + Vector3.new(0, -2, 0), stone, Enum.Material.Cobblestone)

	-- side walls, a solid back wall, and a front wall with an 18-stud doorway for the gate
	for _, side in ipairs({ -1, 1 }) do
		part("LobbyWall", Vector3.new(4, 14, half * 2 + 4), LOBBY_ORIGIN + Vector3.new(side * half, 7, 0), stone, Enum.Material.Brick)
	end
	part("LobbyWall", Vector3.new(half * 2 + 4, 14, 4), LOBBY_ORIGIN + Vector3.new(0, 7, half), stone, Enum.Material.Brick)
	local segment = (half * 2 - 18) / 2
	for _, side in ipairs({ -1, 1 }) do
		part("LobbyWall", Vector3.new(segment, 14, 4), LOBBY_ORIGIN + Vector3.new(side * (9 + segment / 2), 7, -half), stone, Enum.Material.Brick)
	end

	-- four corner posts with braziers on top
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part("LobbyPost", Vector3.new(5, 20, 5), LOBBY_ORIGIN + Vector3.new(sx * (half - 3), 10, sz * (half - 3)), dark, Enum.Material.Slate)
			local bowl = part("LobbyBowl", Vector3.new(6, 1.6, 6), LOBBY_ORIGIN + Vector3.new(sx * (half - 3), 21, sz * (half - 3)), dark, Enum.Material.Metal)
			local flame = part("LobbyFlame", Vector3.new(3.2, 1.6, 3.2), LOBBY_ORIGIN + Vector3.new(sx * (half - 3), 22.4, sz * (half - 3)), fire, Enum.Material.Neon, false)
			local light = Instance.new("PointLight")
			light.Color = fire
			light.Range = 46
			light.Brightness = 2.4
			light.Parent = flame
			bowl.CanQuery = false
		end
	end

	-- a gate on the far wall, purely to make it read as a place with an exit
	part("LobbyGateL", Vector3.new(4, 20, 6), LOBBY_ORIGIN + Vector3.new(-9, 10, -half), light, Enum.Material.Slate)
	part("LobbyGateR", Vector3.new(4, 20, 6), LOBBY_ORIGIN + Vector3.new(9, 10, -half), light, Enum.Material.Slate)
	part("LobbyLintel", Vector3.new(26, 5, 7), LOBBY_ORIGIN + Vector3.new(0, 22, -half), dark, Enum.Material.Slate)

	-- the gate itself: two sliding doors, opened by a key that is hidden in the hall
	local doorLeft = part("LobbyDoorL", Vector3.new(8.6, 18, 1.2), LOBBY_ORIGIN + Vector3.new(-4.6, 9, -half + 0.8), Color3.fromRGB(84, 80, 72), Enum.Material.WoodPlanks)
	local doorRight = part("LobbyDoorR", Vector3.new(8.6, 18, 1.2), LOBBY_ORIGIN + Vector3.new(4.6, 9, -half + 0.8), Color3.fromRGB(84, 80, 72), Enum.Material.WoodPlanks)

	-- what is behind it: a short walkway and a way out of the castle
	part("LobbyExitFloor", Vector3.new(16, 2, 40), LOBBY_ORIGIN + Vector3.new(0, -0.5, -half - 20), stone, Enum.Material.Cobblestone)
	for _, side in ipairs({ -1, 1 }) do
		part("LobbyExitWall", Vector3.new(2, 9, 40), LOBBY_ORIGIN + Vector3.new(side * 8, 4.5, -half - 20), dark, Enum.Material.Brick)
	end
	local farLight = part("LobbyExitLight", Vector3.new(14, 9, 1), LOBBY_ORIGIN + Vector3.new(0, 5, -half - 38), Color3.fromRGB(255, 245, 210), Enum.Material.Neon, false)
	local exitGlow = Instance.new("PointLight")
	exitGlow.Color = Color3.fromRGB(255, 245, 210)
	exitGlow.Range = 60
	exitGlow.Brightness = 3
	exitGlow.Parent = farLight

	-- the notice board: the lobby's leaderboard stand. The clue is on its back.
	part("BoardPostL", Vector3.new(1, 12, 1), LOBBY_ORIGIN + Vector3.new(-7, 7, half - 6), dark, Enum.Material.Wood)
	part("BoardPostR", Vector3.new(1, 12, 1), LOBBY_ORIGIN + Vector3.new(7, 7, half - 6), dark, Enum.Material.Wood)
	local board = part("NoticeBoard", Vector3.new(18, 10, 0.8), LOBBY_ORIGIN + Vector3.new(0, 14, half - 6), Color3.fromRGB(70, 50, 34), Enum.Material.WoodPlanks)
	local front = Instance.new("SurfaceGui")
	front.Face = Enum.NormalId.Front
	front.CanvasSize = Vector2.new(360, 200)
	front.Parent = board
	local frontText = Instance.new("TextLabel")
	frontText.Size = UDim2.fromScale(1, 1)
	frontText.BackgroundTransparency = 1
	frontText.Font = Enum.Font.Antique
	frontText.TextScaled = true
	frontText.TextColor3 = Color3.fromRGB(236, 224, 196)
	frontText.Text = "THE ABYSS\nDEEPEST FLOORS"
	frontText.Parent = front

	-- the clue, on the back of the board, facing the wall: you have to walk behind it
	local back = Instance.new("SurfaceGui")
	back.Face = Enum.NormalId.Back
	back.CanvasSize = Vector2.new(360, 200)
	back.Parent = board
	local backText = Instance.new("TextLabel")
	backText.Size = UDim2.fromScale(1, 1)
	backText.BackgroundTransparency = 1
	backText.Font = Enum.Font.Antique
	backText.TextScaled = true
	backText.TextColor3 = Color3.fromRGB(200, 60, 50)
	backText.Text = "ESCAPE THE CASTLE\nFIND THE KEY"
	backText.Parent = back

	-- the key, tucked against the wall behind a banner, with just enough of a glint
	local keyModel = Instance.new("Model")
	keyModel.Name = "HiddenKey"
	keyModel.Parent = folder
	local keyParts = {
		{ "KeyRing", Vector3.new(2.0, 2.0, 0.4), Vector3.new(0, 0, 0), Enum.PartType.Cylinder },
		{ "KeyShaft", Vector3.new(0.35, 3.2, 0.35), Vector3.new(0, -1.6, 0), nil },
		{ "KeyTooth", Vector3.new(1.1, 0.35, 0.35), Vector3.new(0.6, -3.0, 0), nil },
		{ "KeyTooth2", Vector3.new(0.8, 0.35, 0.35), Vector3.new(0.45, -2.3, 0), nil },
	}
	for _, spec in ipairs(keyParts) do
		local piece = newPart({
			Name = spec[1],
			Size = spec[2],
			Color = Color3.fromRGB(232, 196, 100),
			Material = Enum.Material.Metal,
			CanCollide = false,
			CanQuery = false,
			CFrame = CFrame.new(LOBBY_ORIGIN + Vector3.new(-half + 1.2, 2.2, 8) + spec[3])
				* CFrame.Angles(0, math.rad(90), 0),
		})
		if spec[4] then
			piece.Shape = spec[4]
		end
		piece.Parent = keyModel
		if not keyModel.PrimaryPart then
			keyModel.PrimaryPart = piece
		end
	end
	local keyGlow = Instance.new("PointLight")
	keyGlow.Color = Color3.fromRGB(255, 225, 150)
	keyGlow.Range = 9
	keyGlow.Brightness = 1.2
	keyGlow.Parent = keyModel.PrimaryPart

	local keyClick = Instance.new("ClickDetector")
	keyClick.MaxActivationDistance = 12
	keyClick.Parent = keyModel.PrimaryPart
	-- the click needs to be able to hit the ring itself
	keyModel.PrimaryPart.CanQuery = true

	local gatePrompt = Instance.new("ProximityPrompt")
	gatePrompt.ActionText = "Unlock"
	gatePrompt.ObjectText = "Castle Gate"
	gatePrompt.HoldDuration = 0.6
	gatePrompt.MaxActivationDistance = 10
	gatePrompt.RequiresLineOfSight = false
	gatePrompt.Parent = doorRight

	lobbySecrets = {
		keyClick = keyClick,
		keyModel = keyModel,
		gatePrompt = gatePrompt,
		doorLeft = doorLeft,
		doorRight = doorRight,
		opened = false,
	}

	-- banners on the side walls
	for _, side in ipairs({ -1, 1 }) do
		part("LobbyBanner", Vector3.new(0.3, 10, 7), LOBBY_ORIGIN + Vector3.new(side * (half - 0.4), 11, 0), Color3.fromRGB(92, 52, 58), Enum.Material.Fabric, false)
		part("LobbyBannerTrim", Vector3.new(0.4, 0.8, 7.2), LOBBY_ORIGIN + Vector3.new(side * (half - 0.4), 6.4, 0), gold, Enum.Material.Metal, false)
	end

	-- raised dais and the pad you actually spawn on
	part("LobbyDais", Vector3.new(26, 1, 26), LOBBY_ORIGIN + Vector3.new(0, 0.5, 14), light, Enum.Material.Cobblestone)
	local pad = part("LobbyPad", Vector3.new(18, 0.4, 18), LOBBY_ORIGIN + Vector3.new(0, 1.2, 14), gold, Enum.Material.Neon, false)

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnLocation"
	spawn.Size = Vector3.new(12, 0.8, 12)
	spawn.Position = LOBBY_ORIGIN + Vector3.new(0, 1.6, 14)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Parent = folder

	pad.CanQuery = false
	return folder
end

-- Handed to Game.server so it can wire the key and the gate.
function World.lobbySecrets()
	return lobbySecrets
end

-- Slides both doors into the walls. Called once, when a player unlocks the gate.
function World.openLobbyGate()
	local secrets = lobbySecrets
	if not secrets or secrets.opened then
		return false
	end
	secrets.opened = true
	local info = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local openLeft = secrets.doorLeft.CFrame * CFrame.new(-10.5, 0, 0)
	local openRight = secrets.doorRight.CFrame * CFrame.new(10.5, 0, 0)
	TweenService:Create(secrets.doorLeft, info, { CFrame = openLeft }):Play()
	TweenService:Create(secrets.doorRight, info, { CFrame = openRight }):Play()
	return true
end


-- The Underworld's own furniture: pools of souls set into the floor, obsidian
-- teeth growing out of the walls, old bones, hanging chains, glowing cracks and
-- wisps that drift. Anything listed in `souls` pulses in World.update.
local function buildUnderworldDecor(folder)
	local SOUL = Color3.fromRGB(120, 255, 180)
	local SOUL_DEEP = Color3.fromRGB(52, 190, 132)
	local OBSIDIAN = Color3.fromRGB(24, 20, 30)
	local IRON = Color3.fromRGB(56, 52, 62)
	local BONE = Color3.fromRGB(226, 222, 204)
	local rng = Random.new(7788)
	local half = HALF

	local function put(name, size, cframe, color, material, collide)
		local p = newPart({
			Name = name,
			Size = size,
			Color = color,
			Material = material or Enum.Material.Slate,
			CanCollide = collide ~= false,
		})
		p.CFrame = cframe
		p.Parent = folder
		return p
	end

	-- pools of souls, set into the floor along the walls
	local pools = {
		{ x = -half + 24, z = -26 },
		{ x = -half + 24, z = 38 },
		{ x = half - 24, z = -38 },
		{ x = half - 24, z = 26 },
		{ x = -32, z = -half + 22 },
		{ x = 32, z = -half + 22 },
		{ x = -38, z = half - 22 },
		{ x = 38, z = half - 24 },
	}
	for _, spot in ipairs(pools) do
		local radius = rng:NextNumber(5, 7.5)
		local rim = put("SoulPoolRim", Vector3.new(radius * 2 + 1.6, 0.34, radius * 2 + 1.6),
			CFrame.new(spot.x, 0.08, spot.z) * CFrame.Angles(0, 0, math.rad(90)), OBSIDIAN, Enum.Material.Basalt, false)
		rim.Shape = Enum.PartType.Cylinder
		rim.CanQuery = false

		local pool = put("SoulPool", Vector3.new(radius * 2, 0.12, radius * 2),
			CFrame.new(spot.x, 0.18, spot.z) * CFrame.Angles(0, 0, math.rad(90)), SOUL, Enum.Material.Neon, false)
		pool.Shape = Enum.PartType.Cylinder
		pool.Transparency = 0.28
		pool.CanQuery = false

		local light = Instance.new("PointLight")
		light.Color = SOUL
		light.Range = radius * 3 + 12
		light.Brightness = 1.8
		light.Parent = pool

		souls[#souls + 1] = { part = pool, light = light, seed = spot.x + spot.z, base = 0.28 }
		-- a few stones ringing the pool
		for i = 1, 5 do
			local a = (i / 5) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local s = rng:NextNumber(1, 2.2)
			put("PoolStone", Vector3.new(s, s * 0.7, s * 1.2),
				CFrame.new(spot.x + math.cos(a) * (radius + 1.6), s * 0.35, spot.z + math.sin(a) * (radius + 1.6))
					* CFrame.Angles(rng:NextNumber(-0.2, 0.2), rng:NextNumber(0, 6.2), rng:NextNumber(-0.2, 0.2)),
				OBSIDIAN, Enum.Material.Basalt, false)
		end
	end

	-- obsidian teeth growing out of the floor near the walls
	for i = 1, 16 do
		local side = i % 4
		local along = rng:NextNumber(-half + 16, half - 16)
		local x, z
		if side == 0 then
			x, z = along, -half + 9
		elseif side == 1 then
			x, z = along, half - 9
		elseif side == 2 then
			x, z = -half + 9, along
		else
			x, z = half - 9, along
		end
		local height = rng:NextNumber(4, 12)
		local tilt = CFrame.Angles(rng:NextNumber(-0.22, 0.22), rng:NextNumber(0, 6.2), rng:NextNumber(-0.22, 0.22))
		local tooth = put("ObsidianTooth", Vector3.new(rng:NextNumber(1.8, 3.4), height, rng:NextNumber(1.8, 3.4)),
			CFrame.new(x, height / 2, z) * tilt, OBSIDIAN, Enum.Material.Basalt)
		local crack = put("ObsidianCrack", Vector3.new(0.34, height * 0.55, 0.34),
			tooth.CFrame * CFrame.new(0, 0.1, -1.1), SOUL_DEEP, Enum.Material.Neon, false)
		crack.CanQuery = false
	end

	-- old bones: a few rib cages and skulls, half sunk into the floor
	for i = 1, 9 do
		local a = (i / 9) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local distance = rng:NextNumber(half * 0.55, half - 14)
		local bx = math.cos(a) * distance
		local bz = math.sin(a) * distance
		for rib = 1, 4 do
			put("Rib", Vector3.new(2.4 - rib * 0.25, 0.16, 0.16),
				CFrame.new(bx, 0.35 + rib * 0.06, bz) * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(-8 + rib * 4)),
				BONE, Enum.Material.Slate, false)
		end
		local skull = put("Skull", Vector3.new(1.1, 1.0, 1.3), CFrame.new(bx + 0.6, 0.5, bz - 0.7) * CFrame.Angles(0, rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2)), BONE, Enum.Material.Slate, false)
		put("SkullJaw", Vector3.new(0.9, 0.28, 1.0), skull.CFrame * CFrame.new(0, -0.5, 0.1), BONE, Enum.Material.Slate, false)
		for _, eye in ipairs({ -1, 1 }) do
			put("SkullEye", Vector3.new(0.24, 0.2, 0.12), skull.CFrame * CFrame.new(0.28 * eye, 0.1, -0.66), SOUL, Enum.Material.Neon, false)
		end
	end

	-- chains hanging off the side walls
	for i = 1, 10 do
		local side = (i % 2 == 0) and -1 or 1
		local along = -half + 12 + (i - 1) * ((half * 2 - 24) / 9)
		local drop = rng:NextNumber(6, 14)
		local x = side * (half - 4)
		local z = along
		local chain = put("Chain", Vector3.new(0.3, drop, 0.3),
			CFrame.new(x, 20 - drop / 2, z), IRON, Enum.Material.Metal, false)
		chain.CanQuery = false
		for link = 1, math.floor(drop / 2) do
			put("ChainLink", Vector3.new(0.55, 0.24, 0.55),
				CFrame.new(x, 20 - link * 2, z), IRON, Enum.Material.Metal, false).CanQuery = false
		end
		local hook = put("ChainHook", Vector3.new(0.9, 1.2, 0.9),
			CFrame.new(x, 20 - drop, z), IRON, Enum.Material.Metal, false)
		hook.CanQuery = false
	end

	-- glowing cracks running out from the dais, plus a few in the floor panels
	for i = 1, 10 do
		local a = (i / 10) * math.pi * 2
		local length = rng:NextNumber(half * 0.4, half * 0.8)
		local width = rng:NextNumber(0.22, 0.4)
		put("FloorCrack", Vector3.new(width, 0.06, length),
			CFrame.new(math.cos(a) * (length / 2 + 24), 0.07, math.sin(a) * (length / 2 + 24))
				* CFrame.Angles(0, -a + math.pi / 2, 0), SOUL_DEEP, Enum.Material.Neon, false).CanQuery = false
	end

	-- drifting wisps
	for i = 1, 12 do
		local a = (i / 12) * math.pi * 2
		local distance = rng:NextNumber(30, half - 18)
		local wisp = put("SoulWisp", Vector3.new(1.1, 1.1, 1.1),
			CFrame.new(math.cos(a) * distance, rng:NextNumber(4, 12), math.sin(a) * distance), SOUL, Enum.Material.Neon, false)
		wisp.Shape = Enum.PartType.Ball
		wisp.Transparency = 0.35
		wisp.CanQuery = false
		if i % 3 == 1 then
			local light = Instance.new("PointLight")
			light.Color = SOUL
			light.Range = 18
			light.Brightness = 0.9
			light.Parent = wisp
			souls[#souls + 1] = { part = wisp, light = light, seed = i * 7, bob = wisp.CFrame }
		else
			souls[#souls + 1] = { part = wisp, seed = i * 7, bob = wisp.CFrame }
		end
	end
end

-- The Storm Spire's furniture: white marble buttresses, crystal spires, banners,
-- broken columns, drifting cloud wisps, and lightning that arcs and flickers.
local function buildStormDecor(folder)
	local GOLD = Color3.fromRGB(240, 214, 140)
	local SKY = Color3.fromRGB(150, 215, 255)
	local MARBLE = Color3.fromRGB(238, 242, 250)
	local SHADOW = Color3.fromRGB(150, 164, 190)
	local rng = Random.new(5150)
	local half = HALF

	local function put(name, size, cframe, color, material, collide)
		local p = newPart({
			Name = name,
			Size = size,
			Color = color,
			Material = material or Enum.Material.Marble,
			CanCollide = collide ~= false,
		})
		p.CFrame = cframe
		p.Parent = folder
		return p
	end

	-- tall crystal spires around the walls, each with a glowing tip
	for i = 1, 10 do
		local side = i % 4
		local along = rng:NextNumber(-half + 18, half - 18)
		local x, z
		if side == 0 then
			x, z = along, -half + 10
		elseif side == 1 then
			x, z = along, half - 10
		elseif side == 2 then
			x, z = -half + 10, along
		else
			x, z = half - 10, along
		end
		local height = rng:NextNumber(10, 22)
		local spire = put("Spire", Vector3.new(rng:NextNumber(2.2, 3.6), height, rng:NextNumber(2.2, 3.6)),
			CFrame.new(x, height / 2, z) * CFrame.Angles(rng:NextNumber(-0.08, 0.08), rng:NextNumber(0, 6.2), rng:NextNumber(-0.08, 0.08)),
			MARBLE, Enum.Material.Marble, false)
		put("SpireTip", Vector3.new(1.1, 1.6, 1.1), spire.CFrame * CFrame.new(0, height / 2, 0), SKY, Enum.Material.Neon, false).CanQuery = false
		put("SpireCollar", Vector3.new(3.0, 0.5, 3.0), spire.CFrame * CFrame.new(0, -height / 2 + 1, 0), GOLD, Enum.Material.Metal, false).CanQuery = false
	end

	-- broken columns: a stack of drums with a gap, so it reads as ruined
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local dist = half - 24 - rng:NextNumber(0, 6)
		local x, z = math.cos(a) * dist, math.sin(a) * dist
		local drums = rng:NextInteger(2, 4)
		for d = 1, drums do
			local y = 1.5 + (d - 1) * 3
			put("ColumnDrum", Vector3.new(3.2, 3.0, 3.2), CFrame.new(x, y, z), MARBLE, Enum.Material.Marble)
			put("ColumnBand", Vector3.new(3.5, 0.3, 3.5), CFrame.new(x, y - 1.6, z), GOLD, Enum.Material.Metal, false).CanQuery = false
		end
		if drums < 4 then
			put("ColumnRubble", Vector3.new(2.4, 2.2, 2.4),
				CFrame.new(x + rng:NextNumber(-2, 2), 1.1, z + rng:NextNumber(-2, 2)) * CFrame.Angles(0, rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2)),
				SHADOW, Enum.Material.Marble, false)
		end
	end

	-- banners on the walls: blue cloth with a gold hem
	for _, side in ipairs({ -1, 1 }) do
		for _, along in ipairs({ -half * 0.45, 0, half * 0.45 }) do
			put("Banner", Vector3.new(0.3, 12, 7), CFrame.new(side * (half - 1), 13, along), Color3.fromRGB(64, 110, 186), Enum.Material.Fabric, false).CanQuery = false
			put("BannerHem", Vector3.new(0.4, 0.9, 7.2), CFrame.new(side * (half - 1), 6.6, along), GOLD, Enum.Material.Metal, false).CanQuery = false
		end
	end

	-- drifting cloud wisps, low and slow
	for i = 1, 10 do
		local a = (i / 10) * math.pi * 2
		local dist = rng:NextNumber(30, half - 20)
		local wisp = put("CloudWisp", Vector3.new(rng:NextNumber(6, 11), 2.4, rng:NextNumber(6, 11)),
			CFrame.new(math.cos(a) * dist, rng:NextNumber(3, 9), math.sin(a) * dist), MARBLE, Enum.Material.Neon, false)
		wisp.Transparency = 0.82
		wisp.CanQuery = false
		souls[#souls + 1] = { part = wisp, seed = i * 11, base = 0.82, bob = wisp.CFrame }
	end

	-- lightning arcs strung between the spires: they blink on and off
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2 + 0.3
		local dist = half - 30 - rng:NextNumber(0, 8)
		local x, z = math.cos(a) * dist, math.sin(a) * dist
		local height = rng:NextNumber(12, 20)
		local arc = put("LightningArc", Vector3.new(0.28, height, 0.28), CFrame.new(x, height / 2 + 2, z), SKY, Enum.Material.Neon, false)
		arc.CanQuery = false
		arcs[#arcs + 1] = { part = arc, seed = i * 3.7 }
	end
end

-- Shared furniture for the later dungeons: each theme gets its own props, but the
-- pattern is the same - pools, props along the walls, and something that moves.
local function buildThemeDecor(folder, kind)
	local rng = Random.new(9000 + #kind * 17)
	local half = HALF
	local function put(name, size, cframe, color, material, collide)
		local p = newPart({
			Name = name,
			Size = size,
			Color = color,
			Material = material or Enum.Material.Slate,
			CanCollide = collide ~= false,
		})
		p.CFrame = cframe
		p.Parent = folder
		return p
	end
	local function alongWall(i)
		local side = i % 4
		local t = rng:NextNumber(-half + 16, half - 16)
		if side == 0 then
			return t, -half + 10, 0
		elseif side == 1 then
			return t, half - 10, math.pi
		elseif side == 2 then
			return -half + 10, t, math.pi / 2
		end
		return half - 10, t, -math.pi / 2
	end

	if kind == "water" then
		local TEAL = Color3.fromRGB(120, 235, 215)
		local STONE = Color3.fromRGB(96, 128, 130)
		for i = 1, 6 do
			local x, z, _ = alongWall(i)
			local r = rng:NextNumber(6, 9)
			local rim = put("TideRim", Vector3.new(r * 2 + 1.4, 0.3, r * 2 + 1.4), CFrame.new(x, 0.06, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(44, 68, 72), Enum.Material.Basalt, false)
			rim.Shape = Enum.PartType.Cylinder
			local pool = put("TidePool", Vector3.new(r * 2, 0.1, r * 2), CFrame.new(x, 0.16, z) * CFrame.Angles(0, 0, math.rad(90)), TEAL, Enum.Material.Neon, false)
			pool.Shape = Enum.PartType.Cylinder
			pool.Transparency = 0.3
			pool.CanQuery = false
			local light = Instance.new("PointLight")
			light.Color = TEAL
			light.Range = r * 2.4 + 10
			light.Brightness = 1.5
			light.Parent = pool
			souls[#souls + 1] = { part = pool, light = light, seed = x + z, base = 0.3 }
		end
		-- broken pews and drowned pillars
		for i = 1, 8 do
			local x, z, rot = alongWall(i + 2)
			put("Pew", Vector3.new(7, 1.4, 1.6), CFrame.new(x, 0.7, z) * CFrame.Angles(0, rot + rng:NextNumber(-0.3, 0.3), math.rad(rng:NextNumber(-6, 6))), Color3.fromRGB(66, 52, 38), Enum.Material.Wood)
			local height = rng:NextNumber(8, 14)
			put("DrownedPillar", Vector3.new(2.6, height, 2.6), CFrame.new(x + 4, height / 2, z + 4) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-4, 4))), STONE, Enum.Material.Marble)
			put("Weed", Vector3.new(0.3, 2.6, 0.3), CFrame.new(x - 2, 1.4, z - 1), TEAL, Enum.Material.Neon, false).CanQuery = false
		end
	elseif kind == "blood" then
		local RED = Color3.fromRGB(255, 80, 80)
		local GOLD = Color3.fromRGB(238, 200, 120)
		for i = 1, 8 do
			local x, z, rot = alongWall(i)
			local stand = put("Candelabra", Vector3.new(0.6, 6, 0.6), CFrame.new(x, 3, z), Color3.fromRGB(90, 40, 44), Enum.Material.Metal)
			put("CandleTray", Vector3.new(2.6, 0.3, 2.6), CFrame.new(x, 6, z), GOLD, Enum.Material.Metal)
			for k = 1, 4 do
				local a = (k / 4) * math.pi * 2
				put("Candle", Vector3.new(0.4, 1.0, 0.4), CFrame.new(x + math.cos(a) * 0.9, 6.7, z + math.sin(a) * 0.9), Color3.fromRGB(240, 230, 210), Enum.Material.Slate)
				local flame = put("CandleFlame", Vector3.new(0.34, 0.6, 0.34), CFrame.new(x + math.cos(a) * 0.9, 7.4, z + math.sin(a) * 0.9), RED, Enum.Material.Neon, false)
				local light = Instance.new("PointLight")
				light.Color = RED
				light.Range = 26
				light.Brightness = 1.4
				light.Parent = flame
				souls[#souls + 1] = { part = flame, light = light, seed = i + k, base = 0 }
			end
			put("BloodBanner", Vector3.new(6, 10, 0.24), CFrame.new(x, 13, z) * CFrame.Angles(0, rot, 0), Color3.fromRGB(110, 20, 32), Enum.Material.Fabric, false).CanQuery = false
		end
		for i = 1, 5 do
			local x, z, _ = alongWall(i + 3)
			local rug = put("Rug", Vector3.new(9, 0.08, 22), CFrame.new(x, 0.06, z), Color3.fromRGB(120, 28, 40), Enum.Material.Fabric, false)
			rug.CanQuery = false
		end
	elseif kind == "ash" then
		local EMBER = Color3.fromRGB(255, 150, 60)
		local BURNT = Color3.fromRGB(58, 46, 38)
		for i = 1, 10 do
			local x, z, _ = alongWall(i)
			local height = rng:NextNumber(6, 13)
			put("BurntTrunk", Vector3.new(1.6, height, 1.6), CFrame.new(x, height / 2, z) * CFrame.Angles(rng:NextNumber(-0.1, 0.1), 0, rng:NextNumber(-0.1, 0.1)), BURNT, Enum.Material.Wood)
			for b = 1, 3 do
				put("Branch", Vector3.new(0.5, 3.2, 0.5), CFrame.new(x, height * 0.7, z) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(rng:NextNumber(30, 60) * (b % 2 == 0 and 1 or -1))), BURNT, Enum.Material.Wood, false)
			end
		end
		for i = 1, 7 do
			local x, z, _ = alongWall(i + 2)
			local s = rng:NextNumber(6, 12)
			put("AshDune", Vector3.new(s * 1.6, 1.4, s), CFrame.new(x, 0.6, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color3.fromRGB(150, 130, 108), Enum.Material.Sand, false)
			put("Ember", Vector3.new(0.5, 0.1, 0.5), CFrame.new(x + rng:NextNumber(-4, 4), 0.12, z + rng:NextNumber(-3, 3)), EMBER, Enum.Material.Neon, false).CanQuery = false
		end
	elseif kind == "jungle" then
		local BARK = Color3.fromRGB(78, 60, 40)
		local LEAF = Color3.fromRGB(92, 168, 80)
		local GLOW = Color3.fromRGB(180, 255, 150)
		for i = 1, 9 do
			local x, z, _ = alongWall(i)
			local height = rng:NextNumber(12, 20)
			put("Trunk", Vector3.new(2.0, height, 2.0), CFrame.new(x, height / 2, z), BARK, Enum.Material.Wood)
			put("Canopy", Vector3.new(rng:NextNumber(8, 12), 3.0, rng:NextNumber(8, 12)), CFrame.new(x, height, z), LEAF, Enum.Material.Grass, false).CanQuery = false
			for v = 1, 3 do
				local a = (v / 3) * math.pi * 2
				put("Vine", Vector3.new(0.2, rng:NextNumber(4, 8), 0.2), CFrame.new(x + math.cos(a) * 1.3, height * 0.55, z + math.sin(a) * 1.3), LEAF, Enum.Material.Grass, false).CanQuery = false
			end
		end
		for i = 1, 10 do
			local x, z, _ = alongWall(i + 4)
			local s = rng:NextNumber(1.4, 3)
			put("MossRock", Vector3.new(s * 1.6, s, s * 1.4), CFrame.new(x, s * 0.5, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color3.fromRGB(110, 124, 96), Enum.Material.Slate, false)
			put("GlowFern", Vector3.new(0.5, 0.9, 0.5), CFrame.new(x + 1.5, 0.5, z + 1), GLOW, Enum.Material.Neon, false).CanQuery = false
		end
	elseif kind == "clockwork" then
		local BRASS = Color3.fromRGB(198, 158, 92)
		local IRON = Color3.fromRGB(96, 92, 86)
		local GLOW = Color3.fromRGB(255, 190, 90)
		for i = 1, 10 do
			local x, z, rot = alongWall(i)
			local size = rng:NextNumber(5, 9)
			local gear = put("WallGear", Vector3.new(size, 0.6, size), CFrame.new(x, rng:NextNumber(8, 16), z) * CFrame.Angles(0, rot + math.pi / 2, math.rad(90)), BRASS, Enum.Material.Metal, false)
			gear.CanQuery = false
			put("GearHub", Vector3.new(size * 0.3, 0.9, size * 0.3), gear.CFrame, IRON, Enum.Material.Metal, false).CanQuery = false
		end
		for i = 1, 8 do
			local x, z, _ = alongWall(i + 2)
			put("Crate", Vector3.new(3, 3, 3), CFrame.new(x, 1.5, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), BRASS, Enum.Material.Metal)
			put("Pipe", Vector3.new(0.7, rng:NextNumber(6, 12), 0.7), CFrame.new(x, 4, z + 2), IRON, Enum.Material.Metal, false)
			local spark = put("SparkVent", Vector3.new(0.5, 0.5, 0.5), CFrame.new(x, 0.6, z - 1.8), GLOW, Enum.Material.Neon, false)
			spark.CanQuery = false
			arcs[#arcs + 1] = { part = spark, seed = i * 2.3 }
		end
	elseif kind == "void" then
		local GLOW = Color3.fromRGB(200, 130, 255)
		local ROCK = Color3.fromRGB(40, 32, 56)
		for i = 1, 10 do
			local x, z, _ = alongWall(i)
			local size = rng:NextNumber(3, 6)
			local rock = put("FloatingRock", Vector3.new(size, size * 0.8, size), CFrame.new(x, rng:NextNumber(6, 16), z) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 6), rng:NextNumber(0, 3)), ROCK, Enum.Material.Basalt, false)
			rock.CanQuery = false
			souls[#souls + 1] = { part = rock, seed = i * 5.5, bob = rock.CFrame }
			put("RiftShard", Vector3.new(0.4, rng:NextNumber(3, 7), 0.4), CFrame.new(x + 2, rng:NextNumber(5, 12), z + 2) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-20, 20))), GLOW, Enum.Material.Neon, false).CanQuery = false
		end
		for i = 1, 6 do
			local x, z, _ = alongWall(i + 3)
			local ring = put("VoidRing", Vector3.new(rng:NextNumber(6, 10), 0.25, rng:NextNumber(6, 10)), CFrame.new(x, 0.3, z), GLOW, Enum.Material.Neon, false)
			ring.Transparency = 0.45
			ring.CanQuery = false
			souls[#souls + 1] = { part = ring, seed = i * 9, base = 0.45 }
		end
	end
end

-- The Frozen Crypt's own furniture: icicles off the battlements, ice shards along the
-- ground, drifts against the walls and frost crystals on the pillars.
local function buildIceDecor(folder)
	local ICE = Color3.fromRGB(196, 232, 255)
	local ICE_DEEP = Color3.fromRGB(126, 186, 224)

	for _, side in ipairs({ -1, 1 }) do
		for i = -(HALF - 12), HALF - 12, 13 do
			local length = 4 + (math.abs(i) % 13) * 0.5
			-- icicles under the north/south walls
			local icicleA = newPart({
				Name = "Icicle",
				Size = Vector3.new(0.9, length, 0.9),
				Position = Vector3.new(i, 24 - length / 2, side * (HALF - 4)),
				Color = ICE,
				Material = Enum.Material.Ice,
				Transparency = 0.18,
				CanCollide = false,
				CanQuery = false,
			})
			icicleA.Parent = folder

			-- and under the east/west walls (the Saturation trick keeps them varied)
			local icicleB = newPart({
				Name = "Icicle",
				Size = Vector3.new(0.9, length * 0.8, 0.9),
				Position = Vector3.new(side * (HALF - 4), 24 - length * 0.4, i),
				Color = ICE,
				Material = Enum.Material.Ice,
				Transparency = 0.22,
				CanCollide = false,
				CanQuery = false,
			})
			icicleB.Parent = folder
		end
	end

	local spread = HALF / 90
	for _, spot in ipairs({
		{ -62 * spread, 62 * spread }, { 62 * spread, 62 * spread }, { -62 * spread, -62 * spread }, { 62 * spread, -62 * spread },
		{ -30, 8 }, { 30, 8 }, { 0, -48 },
	}) do
		for i = 1, 3 do
			local height = 4 + i * 2
			local shard = newPart({
				Name = "IceShard",
				Size = Vector3.new(1.3, height, 1.3),
				CFrame = CFrame.new(spot[1] + (i - 2) * 2.4, height / 2, spot[2] + (i - 2) * 1.6)
					* CFrame.Angles(0, 0, math.rad((i - 2) * 14)),
				Color = (i == 2) and ICE or ICE_DEEP,
				Material = Enum.Material.Ice,
				Transparency = 0.1,
			})
			shard.Parent = folder

			local glow = Instance.new("PointLight")
			glow.Color = Color3.fromRGB(150, 220, 255)
			glow.Range = 14
			glow.Brightness = 0.9
			glow.Parent = shard
		end
	end

	for i = -(HALF - 10), HALF - 10, 32 do
		for _, side in ipairs({ -1, 1 }) do
			local drift = newPart({
				Name = "SnowDrift",
				Size = Vector3.new(24, 1.1, 9),
				Position = Vector3.new(i, 0.35, side * (HALF - 11)),
				Color = Color3.fromRGB(238, 246, 255),
				Material = Enum.Material.Snow,
				CanCollide = false,
			})
			drift.Parent = folder
		end
	end
end

-- Spires, buttresses and old bones: what makes the crypt read as a different place
-- rather than the keep with different paint.
local function buildCryptBones(folder)
	local BONE = Color3.fromRGB(226, 222, 202)
	local BONE_DARK = Color3.fromRGB(184, 180, 160)
	local ICE = Color3.fromRGB(196, 232, 255)

	for _, corner in ipairs({ { -(HALF - 6), -(HALF - 6) }, { HALF - 6, -(HALF - 6) }, { -(HALF - 6), HALF - 6 }, { HALF - 6, HALF - 6 } }) do
		local x, z = corner[1], corner[2]
		for i = 1, 4 do
			local height = 34 - i * 6
			local spire = newPart({
				Name = "IceSpire",
				Size = Vector3.new(9 - i * 1.6, height, 9 - i * 1.6),
				CFrame = CFrame.new(x, 30 + (i - 1) * 5, z) * CFrame.Angles(0, 0, math.rad(6 * (i % 2 == 0 and 1 or -1))),
				Color = ICE,
				Material = Enum.Material.Ice,
				Transparency = 0.12,
			})
			spire.Parent = folder
		end
	end

	for _, side in ipairs({ -1, 1 }) do
		for i = -64, 64, 32 do
			local buttress = newPart({
				Name = "IceButtress",
				Size = Vector3.new(4, 18, 3),
				CFrame = CFrame.new(i, 9, side * (HALF - 4.5)) * CFrame.Angles(0, 0, math.rad(4)),
				Color = ICE,
				Material = Enum.Material.Ice,
				Transparency = 0.18,
			})
			buttress.Parent = folder

			local side2 = newPart({
				Name = "IceButtress",
				Size = Vector3.new(3, 15, 4),
				CFrame = CFrame.new(side * (HALF - 4.5), 7.5, i) * CFrame.Angles(math.rad(-4), 0, 0),
				Color = ICE,
				Material = Enum.Material.Ice,
				Transparency = 0.18,
			})
			side2.Parent = folder
		end
	end

	-- old adventurers who did not make it out
	for _, pile in ipairs({ { -52, 30 }, { 46, -36 }, { -30, -60 }, { 58, 44 } }) do
		local x, z = pile[1], pile[2]
		local skull = newPart({
			Name = "Skull",
			Size = Vector3.new(1.8, 1.6, 1.8),
			Position = Vector3.new(x, 1.1, z),
			Color = BONE,
			Material = Enum.Material.Slate,
			CanCollide = false,
		})
		skull.Parent = folder

		for i = 1, 3 do
			local bone = newPart({
				Name = "Bone",
				Size = Vector3.new(0.5, 0.5, 3.2),
				CFrame = CFrame.new(x + (i - 2) * 1.8, 0.4, z + 1.4)
					* CFrame.Angles(0, math.rad(i * 34), 0),
				Color = BONE_DARK,
				Material = Enum.Material.Slate,
				CanCollide = false,
			})
			bone.Parent = folder
		end
	end
end

-- Loose wall furniture. Without this the courtyard reads as an empty stone box:
-- a few crates, barrels, rubble piles, wall banners, weapon racks and braziers
-- are enough to make the edges feel lived in without blocking the middle where
-- the fighting happens.
local function buildProps(folder)
	local rng = Random.new(2026)
	local wood = Color3.fromRGB(96, 68, 44)
	local woodDark = Color3.fromRGB(64, 45, 30)
	local iron = Color3.fromRGB(72, 76, 84)
	local keepOut = {
		{ x = Config.PlayerSpawn.X, z = Config.PlayerSpawn.Z, r = 16 },
		{ x = 18, z = 66, r = 12 },
	}

	local function freeAt(x, z)
		for _, spot in ipairs(keepOut) do
			if Vector2.new(x - spot.x, z - spot.z).Magnitude < spot.r then
				return false
			end
		end
		return true
	end

	local function placeAt(name, size, cframe, color, material, collide)
		local part = newPart({
			Name = name,
			Size = size,
			Color = color,
			Material = material or Enum.Material.Wood,
			CanCollide = collide ~= false,
		})
		part.CFrame = cframe
		part.Parent = folder
		return part
	end

	local function crate(cf, size)
		placeAt("Crate", size, cf * CFrame.new(0, size.Y / 2, 0), wood, Enum.Material.WoodPlanks)
		for _, sign in ipairs({ -1, 1 }) do
			placeAt("CrateBand", Vector3.new(size.X + 0.2, 0.4, size.Z + 0.2),
				cf * CFrame.new(0, size.Y / 2 + sign * size.Y * 0.34, 0), woodDark, Enum.Material.Wood, false)
		end
		-- one plank laid across the top so it doesn't read as a plain cube
		placeAt("CrateLid", Vector3.new(size.X * 0.35, 0.3, size.Z + 0.3),
			cf * CFrame.new(0, size.Y + 0.1, 0), woodDark, Enum.Material.Wood, false)
	end

	local function barrel(cf, height, radius)
		local body = placeAt("Barrel", Vector3.new(height, radius * 2, radius * 2),
			cf * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			wood, Enum.Material.WoodPlanks)
		body.Shape = Enum.PartType.Cylinder
		for _, y in ipairs({ height * 0.22, height * 0.78 }) do
			local band = placeAt("BarrelBand", Vector3.new(0.5, radius * 2.12, radius * 2.12),
				cf * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), iron, Enum.Material.Metal, false)
			band.Shape = Enum.PartType.Cylinder
		end
	end

	local function rubble(cf, spread)
		for _ = 1, rng:NextInteger(4, 7) do
			local size = rng:NextNumber(0.8, 2.3)
			local chunk = placeAt("Rubble", Vector3.new(size, size * 0.7, size * 1.15),
				cf * CFrame.new(rng:NextNumber(-spread, spread), size * 0.3, rng:NextNumber(-spread, spread))
					* CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6.2), rng:NextNumber(-0.25, 0.25)),
				STONE_DARK, Enum.Material.Slate, false)
			chunk.CanQuery = false
		end
	end

	local function banner(cf)
		-- Hung high on the wall, above torch height, so they never overlap.
		placeAt("BannerPole", Vector3.new(9.5, 0.5, 0.5), cf * CFrame.new(0, 21.3, 0), woodDark, Enum.Material.Wood, false)
		placeAt("BannerCloth", Vector3.new(8, 9, 0.22), cf * CFrame.new(0, 16.5, 0), ROOF_COLOR, Enum.Material.Fabric, false)
		placeAt("BannerTrim", Vector3.new(8.2, 0.75, 0.3), cf * CFrame.new(0, 11.9, 0), GOLD, Enum.Material.Metal, false)
	end

	local function weaponRack(cf)
		for _, sign in ipairs({ -1, 1 }) do
			placeAt("RackPost", Vector3.new(0.6, 7, 0.6), cf * CFrame.new(sign * 4, 3.5, 0), woodDark, Enum.Material.Wood)
		end
		placeAt("RackBar", Vector3.new(9, 0.5, 0.5), cf * CFrame.new(0, 6.2, 0), woodDark, Enum.Material.Wood, false)
		for i = -1, 1 do
			placeAt("RackBlade", Vector3.new(0.35, 8, 0.16),
				cf * CFrame.new(i * 2.4, 4.4, 0.5) * CFrame.Angles(0, 0, math.rad(i * 5)), iron, Enum.Material.Metal, false)
			placeAt("RackHilt", Vector3.new(1.7, 0.35, 0.35),
				cf * CFrame.new(i * 2.4, 8.6, 0.5), GOLD, Enum.Material.Metal, false)
		end
	end

	local function brazier(cf)
		placeAt("BrazierStand", Vector3.new(1.5, 4, 1.5), cf * CFrame.new(0, 2, 0), iron, Enum.Material.Metal)
		placeAt("BrazierBowl", Vector3.new(4.6, 1.6, 4.6), cf * CFrame.new(0, 4.6, 0), iron, Enum.Material.Metal)
		local fire = placeAt("BrazierFire", Vector3.new(2.8, 1.3, 2.8), cf * CFrame.new(0, 5.7, 0), FIRE, Enum.Material.Neon, false)
		local light = Instance.new("PointLight")
		light.Color = FIRE
		light.Range = 36
		light.Brightness = 2.2
		light.Parent = fire
	end

	-- Walk the inside of each wall, leaving the middle (gate) of every wall clear.
	local sides = {
		{ axis = "z", sign = 1 },
		{ axis = "z", sign = -1 },
		{ axis = "x", sign = 1 },
		{ axis = "x", sign = -1 },
	}
	for _, side in ipairs(sides) do
		local t = -(HALF - 18)
		while t <= HALF - 18 do
			local nearGate = math.abs(t) < 22
			local depth = HALF - 7 - rng:NextNumber(0, 4)
			local x, z, rot
			if side.axis == "z" then
				x, z, rot = t, side.sign * depth, 0
			else
				x, z, rot = side.sign * depth, t, math.rad(90)
			end

			if not nearGate and freeAt(x, z) then
				local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rot, 0)
				local roll = rng:NextNumber(0, 1)
				if roll < 0.20 then
					local baseSize = Vector3.new(rng:NextNumber(3, 4.2), rng:NextNumber(3, 4.2), rng:NextNumber(3, 4.2))
					crate(cf, baseSize)
					if rng:NextNumber(0, 1) < 0.45 then
						crate(cf * CFrame.new(0, baseSize.Y, 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0),
							Vector3.new(rng:NextNumber(2, 2.8), rng:NextNumber(2, 2.8), rng:NextNumber(2, 2.8)))
					end
				elseif roll < 0.38 then
					barrel(cf, rng:NextNumber(3.6, 4.6), 1.5)
					if rng:NextNumber(0, 1) < 0.5 then
						barrel(cf * CFrame.new(3.4, 0, 1.2), rng:NextNumber(3.2, 4), 1.3)
					end
				elseif roll < 0.58 then
					rubble(cf, 3.5)
				elseif roll < 0.72 then
					local depthOnWall = HALF - 3.2
					local bx, bz
					if side.axis == "z" then
						bx, bz = t, side.sign * depthOnWall
					else
						bx, bz = side.sign * depthOnWall, t
					end
					banner(CFrame.new(bx, 0, bz) * CFrame.Angles(0, rot, 0))
				elseif roll < 0.85 then
					weaponRack(cf)
				else
					brazier(cf)
				end
			end

			t = t + 17 + rng:NextNumber(0, 7)
		end
	end
end

function World.build(dungeonId)
	local dungeon = Config.dungeon(dungeonId)
	applyTheme(dungeon)

	local preview = workspace:FindFirstChild("ArenaPreview")
	if preview then
		preview:Destroy()
	end
	if arena then
		arena:Destroy()
	end
	torches = {}
	souls = {}
	arcs = {}
	gateLights = {}

	arena = Instance.new("Folder")
	arena.Name = dungeon.name
	arena.Parent = workspace

	setupLighting()
	buildFloor(arena)
	buildWalls(arena)
	buildCornerTowers(arena)
	buildGates(arena)
	buildTorches(arena)
	buildDais(arena)
	buildSpawnPad(arena)
	if theme.ice then
		buildIceDecor(arena)
		buildCryptBones(arena)
	end
	if theme.underworld then
		buildUnderworldDecor(arena)
	end
	if theme.storm then
		buildStormDecor(arena)
	end
	for _, key in ipairs({ "water", "blood", "ash", "jungle", "clockwork", "void" }) do
		if theme[key] then
			buildThemeDecor(arena, key)
		end
	end
	buildProps(arena)

	return {
		folder = arena,
		spawnCFrame = CFrame.new(Config.PlayerSpawn),
	}
end

-- How much bigger this dungeon is than the reference 90-stud half-width.
function World.scale()
	return HALF / 90
end

function World.setRoom(room)
	for _, gate in ipairs(gateLights) do
		if gate.part and gate.part.Parent then
			if room >= Config.MaxRooms then
				gate.part.Color = GATE_GLOW_COLOR
			else
				gate.part.Color = GATE_GLOW_COLOR:Lerp(Color3.fromRGB(255, 255, 255), 0.35)
			end
		end
	end
end

function World.setBossMode(on)
	bossMode = on
	if on then
		Lighting.FogColor = theme.bossFog or theme.fogColor
		Lighting.Ambient = theme.bossAmbient or theme.ambient
	else
		Lighting.FogColor = theme.fogColor
		Lighting.Ambient = theme.ambient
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
	for _, soul in ipairs(souls) do
		if soul.part and soul.part.Parent then
			local pulse = 0.5 + 0.5 * math.noise(t * 1.6, soul.seed)
			if soul.light then
				soul.light.Brightness = 1.1 + pulse * 1.7
			end
			if soul.bob then
				soul.part.CFrame = soul.bob + Vector3.new(0, math.sin(t * 1.1 + soul.seed) * 0.9, 0)
			elseif soul.base then
				soul.part.Transparency = soul.base + pulse * 0.14
			end
		end
	end

	-- lightning: arcs blink, and the whole sky flashes now and then
	for _, arc in ipairs(arcs) do
		if arc.part and arc.part.Parent then
			local blink = math.noise(t * 2.4, arc.seed)
			arc.part.Transparency = blink > 0.05 and 0.25 or 1
		end
	end
	if theme and theme.storm then
		local cycle = t % 11
		local base = theme.brightness or 3
		if cycle < 0.16 then
			Lighting.Brightness = base + 3.5
		elseif cycle < 0.3 then
			Lighting.Brightness = base + 1.2
		else
			Lighting.Brightness = base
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

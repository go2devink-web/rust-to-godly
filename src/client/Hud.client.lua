-- RUST TO GODLY - HUD, crosshair, ability buttons, upgrade cards, input.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Config"))
local SharedClasses = require(ReplicatedStorage:WaitForChild("Classes"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Action = remotes:WaitForChild("Action")
local Pick = remotes:WaitForChild("Pick")
local StateRemote = remotes:WaitForChild("State")
local CardsRemote = remotes:WaitForChild("Cards")
local ToastRemote = remotes:WaitForChild("Toast")
local FlashRemote = remotes:WaitForChild("Flash")
local BuySword = remotes:WaitForChild("BuySword")
local ShopEquipRemote = remotes:WaitForChild("ShopEquip")
local ShopOpenRemote = remotes:WaitForChild("ShopOpen")
local LeaderboardRemote = remotes:WaitForChild("Leaderboard")
local PickTitleRemote = remotes:WaitForChild("PickTitle")
local BuySkinRemote = remotes:WaitForChild("BuySkin")
local SkinRollRemote = remotes:WaitForChild("SkinRoll")
local SkinResultRemote = remotes:WaitForChild("SkinResult")
local SelectDungeonRemote = remotes:WaitForChild("SelectDungeon")
local SelectDifficultyRemote = remotes:WaitForChild("SelectDifficulty")
local HitRemote = remotes:WaitForChild("Hit")
local BuyPassRemote = remotes:WaitForChild("BuyPass")
local SfxRemote = remotes:WaitForChild("Sfx")
local SecretCodeRemote = remotes:WaitForChild("SecretCode")

local GOLD = Color3.fromRGB(232, 190, 96)
local PARCHMENT = Color3.fromRGB(236, 224, 196)

-- Sound: the config maps an event name to an asset id plus volume/pitch. Bundled
-- rbxasset:// sounds are used for the ones Roblox ships with, so this is audible before
-- any upload. Drop a real id in Config.Sounds to replace one.
local function playSfx(eventName, position)
	local def = GameConfig.Sounds and GameConfig.Sounds[eventName]
	if not def or not def.id or def.id == "" or GameConfig.SoundEnabled == false then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = def.id
	sound.Volume = def.volume or 0.4
	local pitch = def.pitch or 1
	if def.jitter then
		pitch = pitch + (math.random() - 0.5) * def.jitter
	end
	sound.PlaybackSpeed = math.max(0.2, pitch)

	if position then
		local part = Instance.new("Part")
		part.Name = "SfxAnchor"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = CFrame.new(position)
		part.Parent = Workspace
		sound.Parent = part
		sound:Play()
		sound.Ended:Connect(function()
			part:Destroy()
		end)
		task.delay(5, function()
			if part.Parent then
				part:Destroy()
			end
		end)
	else
		sound.Parent = SoundService
		sound:Play()
		sound.Ended:Connect(function()
			sound:Destroy()
		end)
	end
end

SfxRemote.OnClientEvent:Connect(function(eventName, position)
	playSfx(eventName, position)
end)

-- ---------------------------------------------------------------------------- music
-- One plucked bass note, pitched to a scale, is the whole orchestra. Patterns change when the
-- boss room starts. A real uploaded track in Config.Music.track replaces this entirely.
local music = GameConfig.Music or {}
local musicMode = "explore"
local currentReverb = nil

local function playMusicNote(semitones, volume)
	local sound = Instance.new("Sound")
	sound.SoundId = music.soundId
	sound.Volume = volume
	sound.PlaybackSpeed = (music.rootPitch or 0.5) * (2 ^ (semitones / 12))
	sound.Parent = SoundService
	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	task.delay(4, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

local function musicLoop()
	while true do
		local boss = musicMode == "boss"
		local pattern = (boss and music.bossPattern) or music.pattern or {}
		local bpm = (boss and music.bossBpm) or music.bpm or 64
		local beat = 60 / math.max(30, bpm)
		for _, step in ipairs(pattern) do
			if GameConfig.Music and GameConfig.Music.enabled and music.soundId and music.soundId ~= "" then
				if step ~= nil then
					playMusicNote(step, music.volume or 0.14)
				end
			end
			task.wait(beat)
		end
	end
end

if music.enabled then
	if music.track and music.track ~= "" then
		local track = Instance.new("Sound")
		track.SoundId = music.track
		track.Looped = true
		track.Volume = music.volume or 0.14
		track.Parent = SoundService
		track:Play()
	else
		task.spawn(musicLoop)
	end
end
local MUTED = Color3.fromRGB(176, 164, 148)
local STONE = Color3.fromRGB(24, 21, 19)
local RED = Color3.fromRGB(206, 62, 62)
local GREEN = Color3.fromRGB(130, 220, 140)

local mouse = player:GetMouse()

local function corner(instance, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = instance
	return c
end

local function stroke(instance, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = instance
	return s
end

local function makeFrame(parent, size, position, color, transparency, radius)
	local f = Instance.new("Frame")
	f.Size = size
	f.Position = position
	f.BackgroundColor3 = color or STONE
	f.BackgroundTransparency = transparency or 0.1
	f.BorderSizePixel = 0
	f.Parent = parent
	if radius then
		corner(f, radius)
	end
	return f
end

local function makeLabel(parent, text, size, position, textSize, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = position
	l.Text = text
	l.TextSize = textSize or 16
	l.TextColor3 = color or PARCHMENT
	l.Font = font or Enum.Font.Gotham
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.Parent = parent
	return l
end

local function aimDir()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	if not root or not camera then
		return nil
	end
	local origin = root.Position + Vector3.new(0, 2, 0)
	local target = mouse.Hit.Position
	local dir = target - origin
	if Vector3.new(dir.X, 0, dir.Z).Magnitude < 4 then
		local look = camera.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z) * 10
	end
	return dir
end

local gui = Instance.new("ScreenGui")
gui.Name = "RustToGodly"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 20
gui.Parent = playerGui

-- Hide Roblox's own health bar and backpack: this game draws its own HP panel.
task.spawn(function()
	local StarterGui = game:GetService("StarterGui")
	for _ = 1, 12 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

local uiScale = Instance.new("UIScale")
uiScale.Parent = gui
local function updateScale()
	local camera = Workspace.CurrentCamera
	if camera then
		-- never scale above 1: anchors like (1, -182) would push the ability buttons off screen
		uiScale.Scale = math.clamp(camera.ViewportSize.X / 1280, 0.7, 1)
	end
end
updateScale()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateScale)

-- top panel
local top = makeFrame(gui, UDim2.fromOffset(360, 76), UDim2.new(0.5, 0, 0, 16), STONE, 0.12, 10)
top.AnchorPoint = Vector2.new(0.5, 0)
stroke(top, GOLD, 1.4)
local roomLabel = makeLabel(top, "ROOM 1 / 5", UDim2.new(1, -20, 0, 30), UDim2.fromOffset(10, 8), 24, GOLD, Enum.Font.Antique)
local phaseLabel = makeLabel(top, "WAITING", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 40), 13, MUTED)

-- boss bar
local bossPanel = makeFrame(gui, UDim2.fromOffset(520, 46), UDim2.new(0.5, 0, 0, 100), STONE, 0.12, 8)
bossPanel.AnchorPoint = Vector2.new(0.5, 0)
bossPanel.Visible = false
local bossName = makeLabel(bossPanel, "CASTLE OGRE", UDim2.fromOffset(500, 18), UDim2.fromOffset(10, 3), 15, RED, Enum.Font.Antique)
local bossBarBack = makeFrame(bossPanel, UDim2.fromOffset(500, 14), UDim2.fromOffset(10, 24), Color3.fromRGB(42, 16, 16), 0, 5)
local bossBar = makeFrame(bossBarBack, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), RED, 0, 5)

-- left panel: hp, sword, boons
local left = makeFrame(gui, UDim2.fromOffset(260, 208), UDim2.new(0, 20, 0, 150), STONE, 0.18, 10)
stroke(left, GOLD, 1.2)
local hpText = makeLabel(left, "HP 110 / 110", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 8), 15, PARCHMENT, Enum.Font.GothamBold)
hpText.TextXAlignment = Enum.TextXAlignment.Left
local hpBarBack = makeFrame(left, UDim2.new(1, -20, 0, 16), UDim2.fromOffset(10, 32), Color3.fromRGB(44, 26, 26), 0, 6)
local hpBar = makeFrame(hpBarBack, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Color3.fromRGB(210, 70, 70), 0, 6)
local swordLabel = makeLabel(left, "Rusty Sword", UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 56), 18, GOLD, Enum.Font.Antique)
swordLabel.TextXAlignment = Enum.TextXAlignment.Left
local dmgLabel = makeLabel(left, "14 damage per swing", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 80), 12, MUTED)
dmgLabel.TextXAlignment = Enum.TextXAlignment.Left
local boonsLabel = makeLabel(left, "No boons yet", UDim2.new(1, -20, 0, 96), UDim2.fromOffset(10, 102), 12, GREEN)
boonsLabel.TextWrapped = true
boonsLabel.TextYAlignment = Enum.TextYAlignment.Top

-- saved coin balance
local coinBadge = makeFrame(gui, UDim2.fromOffset(170, 34), UDim2.new(0, 20, 0, 366), STONE, 0.18, 8)
stroke(coinBadge, GOLD, 1.2)
local coinLabel = makeLabel(coinBadge, "COINS 0", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(12, 0), 15, GOLD, Enum.Font.GothamBold)
coinLabel.TextXAlignment = Enum.TextXAlignment.Left

-- monster coins (earned per kill, spent on swords)
local scrapBadge = makeFrame(gui, UDim2.fromOffset(170, 34), UDim2.new(0, 20, 0, 406), STONE, 0.18, 8)
stroke(scrapBadge, Color3.fromRGB(150, 240, 255), 1.2)
local scrapLabel = makeLabel(scrapBadge, "MONSTER 0", UDim2.new(1, -16, 1, 0), UDim2.fromOffset(12, 0), 14, Color3.fromRGB(150, 240, 255), Enum.Font.GothamBold)
scrapLabel.TextXAlignment = Enum.TextXAlignment.Left

-- class switcher (C)
local classPanel = makeFrame(gui, UDim2.fromOffset(360, 372), UDim2.new(0.5, 0, 0.5, 0), STONE, 0.04, 14)
classPanel.AnchorPoint = Vector2.new(0.5, 0.5)
stroke(classPanel, GOLD, 1.5)
classPanel.Visible = false
makeLabel(classPanel, "CLASS   (C to close)", UDim2.new(1, -40, 0, 28), UDim2.fromOffset(20, 8), 20, GOLD, Enum.Font.Antique)
makeLabel(classPanel, "Only classes you own can be equipped", UDim2.new(1, -40, 0, 16), UDim2.fromOffset(20, 36), 11, MUTED)

local classListFrame = Instance.new("Frame")
classListFrame.BackgroundTransparency = 1
classListFrame.Size = UDim2.fromOffset(320, 300)
classListFrame.Position = UDim2.fromOffset(20, 58)
classListFrame.Parent = classPanel

local classSignature = ""
local suppressShopOpen = false

local function rebuildClassList(state)
	local owned = state.owned or {}
	local set = { Knight = true }
	for _, id in ipairs(owned) do
		set[id] = true
	end

	local order = { "Knight", "Archer", "Mage", "Paladin", "Soldier", "Necromancer", "Angelic" }
	local equipped = state.classId or "Knight"

	for _, child in ipairs(classListFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local row = 0
	for _, id in ipairs(order) do
		if set[id] then
			local def = SharedClasses.get(id)
			if def then
				local button = Instance.new("TextButton")
				button.Size = UDim2.fromOffset(320, 48)
				button.Position = UDim2.fromOffset(0, row * 54)
				button.BackgroundColor3 = Color3.fromRGB(32, 27, 23)
				button.BackgroundTransparency = (id == equipped) and 0.05 or 0.3
				button.Text = ""
				button.BorderSizePixel = 0
				button.Parent = classListFrame
				corner(button, 8)
				stroke(button, def.color, (id == equipped) and 2.2 or 1)

				local name = makeLabel(button, def.name, UDim2.new(1, -140, 0, 22), UDim2.fromOffset(12, 6), 16, def.color, Enum.Font.Antique)
				name.TextXAlignment = Enum.TextXAlignment.Left
				local sub = makeLabel(button, def.rarity, UDim2.new(1, -140, 0, 16), UDim2.fromOffset(12, 26), 10, MUTED)
				sub.TextXAlignment = Enum.TextXAlignment.Left

				local action = makeLabel(button, (id == equipped) and "EQUIPPED" or "EQUIP", UDim2.fromOffset(110, 20), UDim2.new(1, -122, 0.5, -10), 12, (id == equipped) and GREEN or GOLD, Enum.Font.GothamBold)

				if id ~= equipped then
					button.Activated:Connect(function()
						suppressShopOpen = true
						ShopEquipRemote:FireServer(id)
					end)
				end

				row = row + 1
			end
		end
	end
end
-- damage numbers: a floating label at the hit point, gold and bigger on a crit
HitRemote.OnClientEvent:Connect(function(position, amount, crit)
	if typeof(position) ~= "Vector3" or typeof(amount) ~= "number" then
		return
	end

	local anchor = Instance.new("Part")
	anchor.Name = "DamageAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(position + Vector3.new(0, 1.6, 0))
	anchor.Parent = Workspace

	local billboard = Instance.new("BillboardGui")
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.fromOffset(crit and 90 or 64, crit and 34 or 26)
	billboard.Adornee = anchor
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.Position = UDim2.fromOffset(0, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextStrokeTransparency = 0.25
	label.Text = (crit and "CRIT " or "") .. tostring(amount)
	label.TextColor3 = crit and Color3.fromRGB(255, 210, 110) or Color3.fromRGB(255, 244, 228)
	label.Parent = billboard

	TweenService:Create(label, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(0, -30),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()

	task.delay(0.75, function()
		anchor:Destroy()
	end)
end)

local gearPanel = makeFrame(gui, UDim2.fromOffset(740, 430), UDim2.new(0.5, 0, 0.5, 0), STONE, 0.04, 14)
gearPanel.AnchorPoint = Vector2.new(0.5, 0.5)
stroke(gearPanel, GOLD, 1.6)
gearPanel.Visible = false
makeLabel(gearPanel, "GEAR SHOP   (B to close)", UDim2.new(1, -40, 0, 30), UDim2.fromOffset(20, 8), 22, GOLD, Enum.Font.Antique)

local gearCoins = makeLabel(gearPanel, "MONSTER 0", UDim2.new(1, -40, 0, 18), UDim2.new(0, 20, 0, 38), 12, Color3.fromRGB(150, 240, 255))
gearCoins.TextXAlignment = Enum.TextXAlignment.Left

local function makeGearRow(parent, x, y, width, height, title, color, onBuy)
	local row = Instance.new("TextButton")
	row.Size = UDim2.fromOffset(width, height)
	row.Position = UDim2.fromOffset(x, y)
	row.BackgroundColor3 = Color3.fromRGB(32, 27, 23)
	row.BackgroundTransparency = 0.1
	row.Text = ""
	row.BorderSizePixel = 0
	row.Parent = parent
	corner(row, 8)
	local border = stroke(row, color, 1.3)

	local titleLabel = makeLabel(row, title, UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 6), 15, color, Enum.Font.Antique)
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	local sub = makeLabel(row, "", UDim2.new(1, -20, 0, 18), UDim2.fromOffset(10, 28), 11, MUTED)
	sub.TextXAlignment = Enum.TextXAlignment.Left

	row.Activated:Connect(onBuy)
	return { row = row, sub = sub, border = border }
end

makeLabel(gearPanel, "WEAPONS", UDim2.fromOffset(330, 18), UDim2.fromOffset(24, 66), 13, GOLD)

local weaponRows = {}
for index, tier in ipairs({ 2, 3, 4 }) do
	local swordDef = GameConfig.Swords[tier]
	weaponRows[tier] = makeGearRow(gearPanel, 24, 92 + (index - 1) * 96, 692, 88, swordDef.name, swordDef.color, function()
		BuySword:FireServer(tier)
	end)
end

-- ability buttons (labels change with your class)
local SharedClasses = require(ReplicatedStorage:WaitForChild("Classes"))

local ABILITY_SLOTS = {
	{ action = "dash", key = "CTRL", color = Color3.fromRGB(120, 210, 255) },
	{ action = "spin", key = "E", color = Color3.fromRGB(200, 180, 255) },
	{ action = "slam", key = "Q", color = Color3.fromRGB(255, 175, 90) },
	{ action = "rally", key = "R", color = Color3.fromRGB(140, 240, 160) },
}

local COOLDOWN_KEY = {
	dash = "Dash",
	spin = "Spin",
	slam = "Slam",
	rally = "Rally",
	hunter = "Hunter",
	rain = "Rain",
	berserk = "Berserk",
	nova = "Nova",
	meteor = "Meteor",
	chain = "Chain",
	rush = "Rush",
	consecrate = "Consecrate",
	aegis = "Aegis",
	grenade = "Grenade",
	reinforce = "Reinforce",
	airstrike = "Airstrike",
	scythe = "Scythe",
	harvest = "Harvest",
	army = "Army",
	judgement = "Judgement",
	ascend = "Ascend",
	realm = "Realm",
}

local function isChargedClass(id)
	return id == "Archer" or id == "Mage"
end

local abilityBox = Instance.new("Frame")
abilityBox.BackgroundTransparency = 1
abilityBox.Size = UDim2.fromOffset(160, 4 * 60 + 24)
abilityBox.AnchorPoint = Vector2.new(1, 0.5)
abilityBox.Position = UDim2.new(1, -24, 0.5, 0)
abilityBox.Parent = gui

local abilityLayout = Instance.new("UIListLayout")
abilityLayout.Padding = UDim.new(0, 8)
abilityLayout.Parent = abilityBox

local abilityUI = {}
for index, slot in ipairs(ABILITY_SLOTS) do
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(160, 60)
	button.LayoutOrder = index
	button.BackgroundColor3 = STONE
	button.BackgroundTransparency = 0.15
	button.AutoButtonColor = true
	button.Text = ""
	button.BorderSizePixel = 0
	button.Parent = abilityBox
	corner(button, 10)
	local border = stroke(button, slot.color, 1.4)

	local name = makeLabel(button, "DASH", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(12, 8), 15, slot.color, Enum.Font.Antique)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local key = makeLabel(button, slot.key, UDim2.new(1, -20, 0, 18), UDim2.fromOffset(12, 32), 11, MUTED)
	key.TextXAlignment = Enum.TextXAlignment.Left
	local cd = makeLabel(button, "", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), 22, Color3.fromRGB(255, 255, 255), Enum.Font.GothamBold)

	local entry = {
		button = button,
		cd = cd,
		name = name,
		key = key,
		border = border,
		action = slot.action,
		cdKey = COOLDOWN_KEY[slot.action],
	}
	abilityUI[index] = entry

	button.Activated:Connect(function()
		local needsDir = entry.action == "dash" or entry.action == "hunter"
		Action:FireServer(entry.action, needsDir and aimDir() or nil)
	end)
end

local currentClass = "Knight"

local function applyClassUI(classId)
	currentClass = classId or "Knight"
	local def = SharedClasses.get(currentClass) or SharedClasses.get("Knight")
	local map = def.abilities or { E = "spin", Q = "slam", R = "rally" }
	local order = { "dash", map.E, map.Q, map.R }

	for index, action in ipairs(order) do
		local entry = abilityUI[index]
		local info = SharedClasses.abilityInfo[action]
		if entry and info then
			entry.action = action
			entry.cdKey = COOLDOWN_KEY[action] or "Dash"
			entry.name.Text = info.label
			entry.name.TextColor3 = info.color
			entry.key.Text = info.hotkey
			entry.border.Color = info.color
		end
	end

	if currentClass == "Archer" then
		-- hint text is refreshed by the state handler, which is defined further down
	end
end

-- swing button (mainly for touch screens)
local swingButton = Instance.new("TextButton")
swingButton.Size = UDim2.fromOffset(118, 118)
swingButton.AnchorPoint = Vector2.new(1, 1)
swingButton.Position = UDim2.new(1, -24, 1, -24)
swingButton.BackgroundColor3 = Color3.fromRGB(58, 44, 28)
swingButton.BackgroundTransparency = 0.1
swingButton.Text = "SLASH"
swingButton.TextColor3 = GOLD
swingButton.Font = Enum.Font.Antique
swingButton.TextSize = 22
swingButton.BorderSizePixel = 0
swingButton.Parent = gui
corner(swingButton, 60)
stroke(swingButton, GOLD, 2)
swingButton.Activated:Connect(function()
	if isChargedClass(currentClass) then
		Action:FireServer("shoot", aimDir(), 0.45)
	else
		Action:FireServer("swing", aimDir())
	end
end)

-- hint
local hint = makeLabel(gui, "LMB swing (3-hit combo)   -   CTRL sprint   -   S crouch   -   E spin   -   Q slam   -   R rally", UDim2.fromOffset(760, 20), UDim2.new(0.5, 0, 1, -12), 12, MUTED)

local crouchLabel = makeLabel(gui, "CROUCHED  -  SILENT", UDim2.fromOffset(300, 22), UDim2.new(0.5, 0, 1, -36), 13, GOLD, Enum.Font.Antique)
crouchLabel.Visible = false
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.TextTransparency = 0.25

-- hit combo counter
local comboLabel = makeLabel(gui, "", UDim2.fromOffset(640, 44), UDim2.new(0.5, 0, 1, -84), 30, GOLD, Enum.Font.Antique)
comboLabel.AnchorPoint = Vector2.new(0.5, 1)
comboLabel.TextTransparency = 1

-- settings button (top right) + combo visibility toggle
local comboVisible = true

local settingsButton = Instance.new("TextButton")
settingsButton.Size = UDim2.fromOffset(46, 46)
settingsButton.AnchorPoint = Vector2.new(1, 0)
settingsButton.Position = UDim2.new(1, -20, 0, 16)
settingsButton.BackgroundColor3 = STONE
settingsButton.BackgroundTransparency = 0.15
settingsButton.Text = "SET"
settingsButton.TextColor3 = GOLD
settingsButton.Font = Enum.Font.GothamBold
settingsButton.TextSize = 13
settingsButton.BorderSizePixel = 0
settingsButton.Parent = gui
corner(settingsButton, 10)
stroke(settingsButton, GOLD, 1.3)

local settingsPanel = makeFrame(gui, UDim2.fromOffset(260, 156), UDim2.new(1, -20, 0, 70), STONE, 0.04, 10)
settingsPanel.AnchorPoint = Vector2.new(1, 0)
stroke(settingsPanel, GOLD, 1.3)
settingsPanel.Visible = false

makeLabel(settingsPanel, "SETTINGS", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(10, 6), 13, GOLD, Enum.Font.Antique)

local comboSettingsLabel = makeLabel(settingsPanel, "Combo counter", UDim2.new(1, -120, 0, 24), UDim2.fromOffset(12, 34), 13, PARCHMENT)
comboSettingsLabel.TextXAlignment = Enum.TextXAlignment.Left

local comboToggle = Instance.new("TextButton")
comboToggle.Size = UDim2.fromOffset(74, 26)
comboToggle.Position = UDim2.new(1, -86, 0, 33)
comboToggle.BackgroundColor3 = Color3.fromRGB(58, 44, 28)
comboToggle.Text = "ON"
comboToggle.TextColor3 = GREEN
comboToggle.Font = Enum.Font.GothamBold
comboToggle.TextSize = 12
comboToggle.BorderSizePixel = 0
comboToggle.Parent = settingsPanel
corner(comboToggle, 6)

local comboNote = makeLabel(settingsPanel, "Hiding it does not remove the 1.5x buff", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 66), 10, MUTED)
comboNote.TextXAlignment = Enum.TextXAlignment.Left

-- shift lock row
local shiftLockLabel = makeLabel(settingsPanel, "Shift lock  (X)", UDim2.new(1, -120, 0, 24), UDim2.fromOffset(12, 96), 13, PARCHMENT)
shiftLockLabel.TextXAlignment = Enum.TextXAlignment.Left

local shiftLockOn = true

local shiftLockToggle = Instance.new("TextButton")
shiftLockToggle.Size = UDim2.fromOffset(74, 26)
shiftLockToggle.Position = UDim2.new(1, -86, 0, 95)
shiftLockToggle.BackgroundColor3 = Color3.fromRGB(58, 44, 28)
shiftLockToggle.Text = "ON"
shiftLockToggle.TextColor3 = GREEN
shiftLockToggle.Font = Enum.Font.GothamBold
shiftLockToggle.TextSize = 12
shiftLockToggle.BorderSizePixel = 0
shiftLockToggle.Parent = settingsPanel
corner(shiftLockToggle, 6)

local shiftLockNote = makeLabel(settingsPanel, "Locks the camera behind you", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 128), 10, MUTED)
shiftLockNote.TextXAlignment = Enum.TextXAlignment.Left

settingsButton.Activated:Connect(function()
	settingsPanel.Visible = not settingsPanel.Visible
end)

local function refreshShiftLockButton()
	shiftLockToggle.Text = shiftLockOn and "ON" or "OFF"
	shiftLockToggle.TextColor3 = shiftLockOn and GREEN or MUTED
end

local function toggleShiftLock()
	shiftLockOn = not shiftLockOn
	refreshShiftLockButton()
end

shiftLockToggle.Activated:Connect(toggleShiftLock)

comboToggle.Activated:Connect(function()
	comboVisible = not comboVisible
	comboToggle.Text = comboVisible and "ON" or "OFF"
	comboToggle.TextColor3 = comboVisible and GREEN or MUTED
	if not comboVisible then
		comboLabel.TextTransparency = 1
	end
end)

-- dungeon selector (M)
local dungeonButton = Instance.new("TextButton")
dungeonButton.Size = UDim2.fromOffset(46, 46)
dungeonButton.AnchorPoint = Vector2.new(1, 0)
dungeonButton.Position = UDim2.new(1, -74, 0, 16)
dungeonButton.BackgroundColor3 = STONE
dungeonButton.BackgroundTransparency = 0.15
dungeonButton.Text = "MAP"
dungeonButton.TextColor3 = GOLD
dungeonButton.Font = Enum.Font.GothamBold
dungeonButton.TextSize = 13
dungeonButton.BorderSizePixel = 0
dungeonButton.Parent = gui
corner(dungeonButton, 10)
stroke(dungeonButton, GOLD, 1.3)

-- CLASS: opens the class panel. The physical chest in the lobby is gone; this button
-- asks the server to open the panel, and the server refuses during a fight.
local classesButton = Instance.new("TextButton")
classesButton.Size = UDim2.fromOffset(46, 46)
classesButton.AnchorPoint = Vector2.new(1, 0)
classesButton.Position = UDim2.new(1, -126, 0, 16)
classesButton.BackgroundColor3 = STONE
classesButton.BackgroundTransparency = 0.15
classesButton.Text = "CLASS"
classesButton.TextColor3 = GOLD
classesButton.Font = Enum.Font.GothamBold
classesButton.TextSize = 11
classesButton.BorderSizePixel = 0
classesButton.Parent = gui
corner(classesButton, 10)
stroke(classesButton, GOLD, 1.3)

classesButton.Activated:Connect(function()
	playSfx("ui")
	ShopOpenRemote:FireServer()
end)

-- ABYSS board: the five deepest runs. Built once, filled by the server.
local boardPanel = makeFrame(gui, UDim2.fromOffset(212, 232), UDim2.new(1, -16, 0, 70), STONE, 0.25, 10)
boardPanel.AnchorPoint = Vector2.new(1, 0)
boardPanel.Visible = false
stroke(boardPanel, GOLD, 1.2)
local boardTitle = makeLabel(boardPanel, "ABYSS  -  DEEPEST", UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 6), 12, GOLD, Enum.Font.Antique)
boardTitle.TextXAlignment = Enum.TextXAlignment.Left

local boardRows = {}
for i = 1, 5 do
	local row = makeLabel(boardPanel, "", UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 26 + (i - 1) * 25), 12, PARCHMENT)
	row.TextXAlignment = Enum.TextXAlignment.Left
	boardRows[i] = row
end

local boardMine = makeLabel(boardPanel, "", UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 154), 11, GOLD)
boardMine.TextXAlignment = Enum.TextXAlignment.Left

local boardClears = makeLabel(boardPanel, "", UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 174), 10, MUTED)
boardClears.TextXAlignment = Enum.TextXAlignment.Left

local boardRewards = makeLabel(boardPanel, "", UDim2.new(1, -16, 0, 18), UDim2.fromOffset(8, 194), 10, PARCHMENT)
boardRewards.TextXAlignment = Enum.TextXAlignment.Left

LeaderboardRemote.OnClientEvent:Connect(function(list)
	local hasAny = false
	for i, row in ipairs(boardRows) do
		local entry = list and list[i]
		if entry then
			row.Text = i .. ".  " .. tostring(entry.name) .. "    F" .. tostring(entry.floor)
			hasAny = true
		else
			row.Text = ""
		end
	end
	if not hasAny and boardRows[1] then
		boardRows[1].Text = "no runs yet"
	end
end)

-- TITLES: pick which earned title to wear. The list and the unlock states come
-- from the server in the state payload; clicking sends the id back to be checked.
local titleButton = Instance.new("TextButton")
titleButton.Size = UDim2.fromOffset(64, 46)
titleButton.AnchorPoint = Vector2.new(1, 0)
titleButton.Position = UDim2.new(1, -180, 0, 16)
titleButton.BackgroundColor3 = STONE
titleButton.BackgroundTransparency = 0.15
titleButton.Text = "TITLES"
titleButton.TextColor3 = GOLD
titleButton.Font = Enum.Font.GothamBold
titleButton.TextSize = 11
titleButton.BorderSizePixel = 0
titleButton.Parent = gui
corner(titleButton, 10)
stroke(titleButton, GOLD, 1.3)

local titlePanel = makeFrame(gui, UDim2.fromOffset(370, 500), UDim2.new(0.5, 0, 0.5, 0), STONE, 0.04, 14)
titlePanel.AnchorPoint = Vector2.new(0.5, 0.5)
titlePanel.Visible = false
stroke(titlePanel, GOLD, 1.6)
local titleHeader = makeLabel(titlePanel, "TITLES   (Y to close)", UDim2.new(1, -32, 0, 30), UDim2.fromOffset(16, 10), 20, GOLD, Enum.Font.Antique)
titleHeader.TextXAlignment = Enum.TextXAlignment.Left

local titleRows = {}
for i = 1, 12 do
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, -32, 0, 34)
	row.Position = UDim2.fromOffset(16, 52 + (i - 1) * 36)
	row.BackgroundColor3 = Color3.fromRGB(32, 27, 23)
	row.BackgroundTransparency = 0.15
	row.Text = ""
	row.BorderSizePixel = 0
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.Font = Enum.Font.GothamBold
	row.TextSize = 12
	row.TextColor3 = PARCHMENT
	row.Parent = titlePanel
	corner(row, 8)
	local rowStroke = stroke(row, MUTED, 1.2)
	row.Activated:Connect(function()
		if row:GetAttribute("titleId") then
			playSfx("ui")
			PickTitleRemote:FireServer(row:GetAttribute("titleId"))
		end
	end)
	titleRows[i] = { row = row, stroke = rowStroke }
end

titleButton.Activated:Connect(function()
	playSfx("ui")
	titlePanel.Visible = not titlePanel.Visible
end)

-- SKINS: three per sword tier, bought with coins. Purely cosmetic; the server
-- owns the purchase and the chosen skin, this panel just lists and sends.
local skinButton = Instance.new("TextButton")
skinButton.Size = UDim2.fromOffset(64, 46)
skinButton.AnchorPoint = Vector2.new(1, 0)
skinButton.Position = UDim2.new(1, -248, 0, 16)
skinButton.BackgroundColor3 = STONE
skinButton.BackgroundTransparency = 0.15
skinButton.Text = "SKINS"
skinButton.TextColor3 = GOLD
skinButton.Font = Enum.Font.GothamBold
skinButton.TextSize = 11
skinButton.BorderSizePixel = 0
skinButton.Parent = gui
corner(skinButton, 10)
stroke(skinButton, GOLD, 1.3)

local skinPanel = makeFrame(gui, UDim2.fromOffset(430, 520), UDim2.new(0.5, 0, 0.5, 0), STONE, 0.04, 14)
skinPanel.AnchorPoint = Vector2.new(0.5, 0.5)
skinPanel.Visible = false
stroke(skinPanel, GOLD, 1.6)
local skinHeader = makeLabel(skinPanel, "BLADE SKINS   (K to close)", UDim2.new(1, -32, 0, 30), UDim2.fromOffset(16, 10), 18, GOLD, Enum.Font.Antique)
skinHeader.TextXAlignment = Enum.TextXAlignment.Left

local skinRows = {}
local skinRolling = false
local rowIndex = 0
for _, tierDef in ipairs(GameConfig.SkinTiers or GameConfig.Swords) do
	for _, skin in ipairs(GameConfig.skinsFor(tierDef.id)) do
		rowIndex = rowIndex + 1
		local key = tierDef.id .. ":" .. skin.id
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, -32, 0, 28)
		row.Position = UDim2.fromOffset(16, 46 + (rowIndex - 1) * 31)
		row.BackgroundColor3 = Color3.fromRGB(32, 27, 23)
		row.BackgroundTransparency = 0.2
		row.Text = ""
		row.BorderSizePixel = 0
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Font = Enum.Font.GothamBold
		row.TextSize = 11
		row.TextColor3 = PARCHMENT
		row.Parent = skinPanel
		corner(row, 7)
		local rowStroke = stroke(row, MUTED, 1.1)
		row.Activated:Connect(function()
			playSfx("ui")
			BuySkinRemote:FireServer(key)
		end)
		skinRows[rowIndex] = { row = row, stroke = rowStroke, key = key, tier = tierDef, skin = skin }
	end
end

skinButton.Activated:Connect(function()
	playSfx("ui")
	skinPanel.Visible = not skinPanel.Visible
end)

-- roll a random skin: same gamble as the class chest
local skinRollButton = Instance.new("TextButton")
skinRollButton.Size = UDim2.new(1, -32, 0, 34)
skinRollButton.Position = UDim2.fromOffset(16, 432)
skinRollButton.BackgroundColor3 = Color3.fromRGB(32, 27, 23)
skinRollButton.BackgroundTransparency = 0.1
skinRollButton.Text = "ROLL A SKIN  -  " .. tostring((GameConfig.SkinRoll and GameConfig.SkinRoll.cost) or 50) .. " coins"
skinRollButton.TextColor3 = GOLD
skinRollButton.Font = Enum.Font.GothamBold
skinRollButton.TextSize = 13
skinRollButton.BorderSizePixel = 0
skinRollButton.Parent = skinPanel
corner(skinRollButton, 8)
stroke(skinRollButton, GOLD, 1.4)

skinRollButton.Activated:Connect(function()
	if skinRolling then
		return
	end
	playSfx("ui")
	SkinRollRemote:FireServer()
end)

local skinResultLabel = makeLabel(skinPanel, "", UDim2.new(1, -32, 0, 22), UDim2.fromOffset(16, 472), 12, MUTED)
skinResultLabel.TextXAlignment = Enum.TextXAlignment.Left

-- the roll: a highlight hops between rows, then lands on the winner
SkinResultRemote.OnClientEvent:Connect(function(result)
	if typeof(result) ~= "table" then
		return
	end
	if not result.ok then
		skinResultLabel.Text = tostring(result.reason or "No coins")
		skinResultLabel.TextColor3 = RED
		return
	end

	skinRolling = true
	skinResultLabel.Text = "ROLLING..."
	skinResultLabel.TextColor3 = MUTED

	task.spawn(function()
		local finishing = os.clock() + 1.2
		while os.clock() < finishing do
			for _, entry in ipairs(skinRows) do
				entry.stroke.Color = MUTED
				entry.row.BackgroundTransparency = 0.45
			end
			local hop = skinRows[math.random(1, #skinRows)]
			if hop then
				hop.stroke.Color = GOLD
				hop.row.BackgroundTransparency = 0.05
			end
			playSfx("ui")
			task.wait(0.07)
		end

		for _, entry in ipairs(skinRows) do
			entry.stroke.Color = MUTED
			entry.row.BackgroundTransparency = 0.45
			if entry.key == result.key then
				entry.stroke.Color = GOLD
				entry.stroke.Thickness = 2
				entry.row.BackgroundTransparency = 0
				entry.row.TextColor3 = GOLD
			end
		end

		if result.isNew then
			skinResultLabel.Text = "NEW SKIN: " .. tostring(result.tierName) .. " - " .. tostring(result.skinName)
			skinResultLabel.TextColor3 = GOLD
			playSfx("coin")
		else
			skinResultLabel.Text = "DUPLICATE  -  +" .. tostring(result.refund) .. " coins back"
			skinResultLabel.TextColor3 = MUTED
		end
		skinRolling = false
	end)
end)

-- game pass banner: long bar on the left edge (the right edge is the ability column),
-- game pass banner: long bar on the left edge (the right edge is the ability column),
-- sitting in the lower half so it clears the HP/sword panel. All three passes are rainbow.
local RAINBOW_STEPS = 40
local rainbowSequences = {}
for step = 0, RAINBOW_STEPS - 1 do
	local keys = {}
	for i = 0, 6 do
		local t = i / 6
		local hue = (t + step / RAINBOW_STEPS) % 1
		keys[#keys + 1] = ColorSequenceKeypoint.new(t, Color3.fromHSV(hue, 0.7, 1))
	end
	rainbowSequences[step] = ColorSequence.new(keys)
end

local OWNED_SEQUENCE = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 86, 48)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(98, 204, 126)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 86, 48)),
})

local passOwned = false
local coinOwned = false
local damageOwned = false

-- The bundle sits at the top of a three-row column on the left edge, above the two
-- boost pills, so all three read as one group of things you can buy.
local PASS_BAR_WIDTH = 150
local PASS_BAR_HEIGHT = 46
local PASS_COLUMN_X = 74

local passButton = Instance.new("TextButton")
passButton.Size = UDim2.fromOffset(PASS_BAR_WIDTH, PASS_BAR_HEIGHT)
passButton.AnchorPoint = Vector2.new(0, 0.5)
passButton.Position = UDim2.new(0, PASS_COLUMN_X, 0.78, -86)
passButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
passButton.BackgroundTransparency = 0
passButton.Text = "GODLY BUNDLE"
passButton.TextColor3 = Color3.fromRGB(255, 255, 255)
passButton.TextStrokeColor3 = Color3.fromRGB(24, 12, 32)
passButton.TextStrokeTransparency = 0.2
passButton.Font = Enum.Font.GothamBlack
passButton.TextSize = 14
passButton.BorderSizePixel = 0
passButton.Parent = gui
passButton.ZIndex = 4
corner(passButton, 12)
local passStroke = stroke(passButton, Color3.fromRGB(255, 255, 255), 1.6)
passButton.ClipsDescendants = true

local passGradient = Instance.new("UIGradient")
passGradient.Rotation = 0
passGradient.Color = rainbowSequences[1]
passGradient.Parent = passButton

-- shine that sweeps along the bar every few seconds
local passShine = Instance.new("Frame")
passShine.Size = UDim2.fromScale(0.22, 1)
passShine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
passShine.BackgroundTransparency = 0.72
passShine.BorderSizePixel = 0
passShine.ZIndex = 5
passShine.Parent = passButton
local shineGradient = Instance.new("UIGradient")
shineGradient.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.5, 0),
	NumberSequenceKeypoint.new(1, 1),
})
shineGradient.Parent = passShine

local passTag = Instance.new("TextLabel")
passTag.Size = UDim2.fromOffset(60, 22)
passTag.AnchorPoint = Vector2.new(0.5, 0.5)
passTag.Position = UDim2.fromScale(0.78, 0.5)
passTag.BackgroundColor3 = Color3.fromRGB(28, 18, 36)
passTag.BackgroundTransparency = 0.25
passTag.BorderSizePixel = 0
passTag.Text = "BEST VALUE"
passTag.TextColor3 = Color3.fromRGB(255, 255, 255)
passTag.Font = Enum.Font.GothamBold
passTag.TextSize = 10
passTag.ZIndex = 6
passTag.Parent = passButton
corner(passTag, 5)
stroke(passTag, Color3.fromRGB(255, 255, 255), 1)

passButton.Activated:Connect(function()
	playSfx("ui")
	BuyPassRemote:FireServer("godly")
end)

-- the two boosts that sit next to the bundle: 2x Money and 2x Damage
local coinGradient = nil
local damageGradient = nil

local function boostPill(text, yOffset, key)
	local pill = Instance.new("TextButton")
	pill.Size = UDim2.fromOffset(PASS_BAR_WIDTH, 42)
	pill.AnchorPoint = Vector2.new(0, 0.5)
	pill.Position = UDim2.new(0, PASS_COLUMN_X, 0.78, yOffset)
	pill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	pill.BackgroundTransparency = 0
	pill.Text = text
	pill.TextColor3 = Color3.fromRGB(255, 255, 255)
	pill.TextStrokeColor3 = Color3.fromRGB(24, 12, 32)
	pill.TextStrokeTransparency = 0.2
	pill.Font = Enum.Font.GothamBold
	pill.TextSize = 13
	pill.BorderSizePixel = 0
	pill.Parent = gui
	pill.ZIndex = 4
	corner(pill, 9)
	stroke(pill, Color3.fromRGB(255, 255, 255), 1.3)
	pill.ClipsDescendants = true

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = rainbowSequences[1]
	gradient.Parent = pill

	pill.Activated:Connect(function()
		playSfx("ui")
		BuyPassRemote:FireServer(key)
	end)
	return pill, gradient
end

local coinPill
local damagePill
coinPill, coinGradient = boostPill("2x MONEY", -34, "coins")
damagePill, damageGradient = boostPill("2x DAMAGE", 34, "damage")

-- one loop drives all three: rainbow cycling, plus the shake while the bundle is unowned
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local stepIndex = math.floor(t * 16) % RAINBOW_STEPS + 1
	local sequence = rainbowSequences[stepIndex]

	passGradient.Color = passOwned and OWNED_SEQUENCE or sequence
	coinGradient.Color = coinOwned and OWNED_SEQUENCE or sequence
	damageGradient.Color = damageOwned and OWNED_SEQUENCE or sequence

	if passOwned then
		return
	end
	passButton.Rotation = math.sin(t * 8.5) * 0.9
	local pop = math.max(0, math.sin(t * 0.9)) ^ 14 * 0.07
	local pulse = 1 + math.sin(t * 3.2) * 0.022 + pop
	passButton.Size = UDim2.fromOffset(PASS_BAR_WIDTH * pulse, PASS_BAR_HEIGHT * pulse)
	passStroke.Thickness = 1.5 + (math.sin(t * 3.2) + 1) * 0.55
	passShine.Position = UDim2.fromScale(-0.3 + ((t % 3.6) / 3.6) * 1.6, 0)
end)

-- dungeon selector (M): an isometric castle, arrows move along the dungeon chain.
-- left = easier, right = harder. Order comes from Config.Dungeons.
local DUNGEON_ICONS = {
	keep = {
		ground = Color3.fromRGB(56, 50, 42),
		court = Color3.fromRGB(98, 116, 76),
		stone = Color3.fromRGB(126, 120, 110),
		stoneDark = Color3.fromRGB(88, 84, 78),
		stoneLight = Color3.fromRGB(162, 156, 144),
		tower = Color3.fromRGB(150, 144, 132),
		roof = Color3.fromRGB(126, 64, 66),
		accent = GOLD,
	},
	crypt = {
		ground = Color3.fromRGB(28, 36, 52),
		court = Color3.fromRGB(122, 178, 206),
		stone = Color3.fromRGB(94, 110, 134),
		stoneDark = Color3.fromRGB(62, 76, 96),
		stoneLight = Color3.fromRGB(136, 158, 184),
		tower = Color3.fromRGB(132, 152, 178),
		roof = Color3.fromRGB(66, 92, 128),
		accent = Color3.fromRGB(150, 225, 255),
	},
	underworld = {
		ground = Color3.fromRGB(20, 16, 26),
		court = Color3.fromRGB(70, 190, 130), -- soulfire in the courtyard
		stone = Color3.fromRGB(78, 66, 92),
		stoneDark = Color3.fromRGB(36, 30, 46),
		stoneLight = Color3.fromRGB(112, 96, 128),
		tower = Color3.fromRGB(96, 82, 114),
		roof = Color3.fromRGB(126, 44, 96),
		accent = Color3.fromRGB(140, 255, 190),
	},
	storm = {
		ground = Color3.fromRGB(70, 96, 138),
		court = Color3.fromRGB(196, 226, 252),
		stone = Color3.fromRGB(206, 214, 228),
		stoneDark = Color3.fromRGB(140, 152, 174),
		stoneLight = Color3.fromRGB(244, 248, 255),
		tower = Color3.fromRGB(224, 232, 246),
		roof = Color3.fromRGB(64, 110, 186),
		accent = Color3.fromRGB(240, 214, 140),
	},
	sunken = {
		ground = Color3.fromRGB(28, 52, 56),
		court = Color3.fromRGB(96, 190, 180),
		stone = Color3.fromRGB(110, 142, 144),
		stoneDark = Color3.fromRGB(56, 80, 84),
		stoneLight = Color3.fromRGB(164, 194, 194),
		tower = Color3.fromRGB(132, 164, 166),
		roof = Color3.fromRGB(52, 104, 116),
		accent = Color3.fromRGB(120, 235, 215),
	},
	blood = {
		ground = Color3.fromRGB(28, 14, 18),
		court = Color3.fromRGB(150, 40, 52),
		stone = Color3.fromRGB(120, 60, 68),
		stoneDark = Color3.fromRGB(60, 26, 32),
		stoneLight = Color3.fromRGB(172, 104, 108),
		tower = Color3.fromRGB(140, 76, 82),
		roof = Color3.fromRGB(132, 32, 46),
		accent = Color3.fromRGB(238, 200, 120),
	},
	ash = {
		ground = Color3.fromRGB(96, 78, 60),
		court = Color3.fromRGB(198, 170, 132),
		stone = Color3.fromRGB(150, 128, 106),
		stoneDark = Color3.fromRGB(96, 78, 62),
		stoneLight = Color3.fromRGB(198, 174, 146),
		tower = Color3.fromRGB(168, 144, 118),
		roof = Color3.fromRGB(132, 90, 64),
		accent = Color3.fromRGB(255, 176, 96),
	},
	verdant = {
		ground = Color3.fromRGB(34, 52, 34),
		court = Color3.fromRGB(108, 172, 96),
		stone = Color3.fromRGB(112, 136, 96),
		stoneDark = Color3.fromRGB(62, 82, 54),
		stoneLight = Color3.fromRGB(160, 186, 132),
		tower = Color3.fromRGB(132, 158, 112),
		roof = Color3.fromRGB(64, 108, 70),
		accent = Color3.fromRGB(226, 232, 150),
	},
	clockwork = {
		ground = Color3.fromRGB(44, 36, 26),
		court = Color3.fromRGB(198, 158, 92),
		stone = Color3.fromRGB(140, 116, 80),
		stoneDark = Color3.fromRGB(74, 60, 42),
		stoneLight = Color3.fromRGB(196, 168, 116),
		tower = Color3.fromRGB(160, 134, 94),
		roof = Color3.fromRGB(108, 80, 48),
		accent = Color3.fromRGB(255, 200, 110),
	},
	void = {
		ground = Color3.fromRGB(18, 12, 28),
		court = Color3.fromRGB(120, 78, 170),
		stone = Color3.fromRGB(92, 74, 124),
		stoneDark = Color3.fromRGB(52, 40, 72),
		stoneLight = Color3.fromRGB(140, 118, 180),
		tower = Color3.fromRGB(108, 88, 146),
		roof = Color3.fromRGB(120, 60, 168),
		accent = Color3.fromRGB(210, 160, 255),
	},
}
local DEFAULT_ICON = DUNGEON_ICONS.keep

local function iconPart(parent, color, px, py, sx, sy, shape)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(px, py)
	f.Size = UDim2.fromScale(sx, sy)
	f.Parent = parent
	if shape == "circle" then
		corner(f, 100)
	elseif shape == "square" then
		corner(f, 2)
	end
	return f
end

local function iconDot(parent, color, px, py, diameter)
	-- fixed pixel size so towers stay round inside a wide box
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(px, py)
	f.Size = UDim2.fromOffset(diameter, diameter)
	f.Parent = parent
	corner(f, diameter)
	return f
end

local function makeCastleIcon(parent, palette)
	-- Isometric castle: the near corner faces the viewer, both walls run away from it,
	-- every course of bricks is its own frame, so the walls read as built stone.
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundColor3 = palette.ground
	holder.BorderSizePixel = 0
	holder.Parent = parent
	corner(holder, 10)
	holder.ClipsDescendants = true

	local BRICK_W = 12
	local ROW_H = 10
	local ROWS = 7
	local COLS = 7
	local SKEW = 5
	local CORNER_X = 130
	local BASE_Y = 146
	local WALL_H = ROWS * ROW_H

	local function box(x, y, w, h, color, radius)
		local f = Instance.new("Frame")
		f.Position = UDim2.fromOffset(x, y)
		f.Size = UDim2.fromOffset(w, h)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Parent = holder
		if radius then
			corner(f, radius)
		end
		return f
	end

	local function noise(seed)
		local n = math.sin(seed * 12.9898) * 43758.5453
		return (n - math.floor(n)) - 0.5
	end

	local function tone(base, shade, jitterSeed)
		local j = noise(jitterSeed) * 16
		return Color3.fromRGB(
			math.clamp(math.floor(base.R * 255 * shade + j), 0, 255),
			math.clamp(math.floor(base.G * 255 * shade + j), 0, 255),
			math.clamp(math.floor(base.B * 255 * shade + j), 0, 255)
		)
	end

	-- ground: a rotated square reads as a diamond from this angle
	local ground = box(-28, BASE_Y - 22, 316, 80, palette.ground)
	ground.Rotation = 0
	local diamond = box(0, 0, 150, 150, palette.court)
	diamond.AnchorPoint = Vector2.new(0.5, 0.5)
	diamond.Position = UDim2.fromOffset(CORNER_X, BASE_Y - 4)
	diamond.Rotation = 45
	diamond.Size = UDim2.fromOffset(130, 60)
	diamond.BackgroundTransparency = 0.25

	for direction = -1, 1, 2 do
		for r = 0, ROWS - 1 do
			local y = BASE_Y - (r + 1) * ROW_H
			local shift = (r + 1) * SKEW * direction
			for c = 0, COLS - 1 do
				local x
				if direction < 0 then
					x = CORNER_X + shift - (c + 1) * BRICK_W
				else
					x = CORNER_X + shift + c * BRICK_W
				end
				local base = (direction < 0) and palette.stoneDark or palette.stone
				local shade = 1 - r * 0.045
				box(x, y, BRICK_W - 1.5, ROW_H - 1.5, tone(base, shade, r * 31 + c * 7 + direction * 13), 1)
			end
		end

		-- battlements along the top of the wall
		local topY = BASE_Y - WALL_H
		local shift = ROWS * SKEW * direction
		for c = 0, COLS - 1, 2 do
			local x
			if direction < 0 then
				x = CORNER_X + shift - (c + 1) * BRICK_W
			else
				x = CORNER_X + shift + c * BRICK_W
			end
			box(x, topY - 5, BRICK_W - 1.5, 5, tone(palette.stoneLight, 1, c + direction), 1)
		end
	end

	local function tower(cx, baseY, height, width, bodyColor, capColor)
		box(cx - width / 2, baseY - height, width, height, bodyColor, 2)
		local band = baseY - height + 8
		while band < baseY do
			box(cx - width / 2, band, width, 1.6, palette.stoneDark)
			band = band + 9
		end
		box(cx - width / 2 - 2, baseY - height - 6, width + 4, 6, capColor, 1)
		for i = 0, 2 do
			box(cx - width / 2 - 2 + i * ((width + 4) / 3) + 1, baseY - height - 11, (width + 4) / 3 - 3, 6, capColor, 1)
		end
	end

	tower(CORNER_X - COLS * BRICK_W - ROWS * SKEW + 6, BASE_Y - WALL_H, 34, 22, palette.stoneDark, palette.stone)
	tower(CORNER_X + COLS * BRICK_W + ROWS * SKEW - 6, BASE_Y - WALL_H, 34, 22, palette.stone, palette.stoneLight)
	tower(CORNER_X, BASE_Y, 58, 26, palette.stone, palette.stoneLight)

	-- gate
	box(CORNER_X - 7, BASE_Y - 20, 14, 20, Color3.fromRGB(30, 26, 24), 6)
	box(CORNER_X - 7, BASE_Y - 26, 14, 7, Color3.fromRGB(30, 26, 24), 3)

	-- flag
	box(CORNER_X - 1, BASE_Y - 80, 2, 22, Color3.fromRGB(70, 62, 52))
	local flag = box(CORNER_X + 1, BASE_Y - 80, 15, 10, palette.roof)
	flag.Rotation = -8

	stroke(holder, GOLD, 1.2)
	return holder
end

local dungeonPanel = makeFrame(gui, UDim2.fromOffset(320, 430), UDim2.new(1, -74, 0, 70), STONE, 0.04, 10)
dungeonPanel.AnchorPoint = Vector2.new(1, 0)
stroke(dungeonPanel, GOLD, 1.3)
dungeonPanel.Visible = false
makeLabel(dungeonPanel, "DUNGEONS   (M to close)", UDim2.new(1, -24, 0, 20), UDim2.fromOffset(12, 6), 13, GOLD, Enum.Font.Antique)

local function dungeonArrow(parent, text, x)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(26, 170)
	button.Position = UDim2.fromOffset(x, 28)
	button.BackgroundColor3 = Color3.fromRGB(30, 25, 21)
	button.BackgroundTransparency = 0.25
	button.Text = text
	button.TextColor3 = GOLD
	button.Font = Enum.Font.GothamBold
	button.TextSize = 26
	button.BorderSizePixel = 0
	button.Parent = parent
	corner(button, 8)
	stroke(button, GOLD, 1.1)
	return button
end

local dungeonIconHolder = Instance.new("Frame")
dungeonIconHolder.Size = UDim2.fromOffset(260, 170)
dungeonIconHolder.Position = UDim2.fromOffset(30, 28)
dungeonIconHolder.BackgroundTransparency = 1
dungeonIconHolder.Parent = dungeonPanel

local leftArrow = dungeonArrow(dungeonPanel, "<", 2)
local rightArrow = dungeonArrow(dungeonPanel, ">", 292)

local dungeonName = makeLabel(dungeonPanel, "", UDim2.new(1, -24, 0, 26), UDim2.fromOffset(12, 206), 19, GOLD, Enum.Font.Antique)
local dungeonIndexLabel = makeLabel(dungeonPanel, "", UDim2.fromOffset(44, 18), UDim2.fromOffset(12, 232), 10, MUTED, Enum.Font.GothamBold)
dungeonIndexLabel.TextXAlignment = Enum.TextXAlignment.Left
local dungeonBadge = makeLabel(dungeonPanel, "", UDim2.new(1, -70, 0, 18), UDim2.fromOffset(12, 232), 10, GOLD, Enum.Font.GothamBold)
local dungeonDesc = makeLabel(dungeonPanel, "", UDim2.new(1, -30, 0, 46), UDim2.fromOffset(15, 252), 11, MUTED)
dungeonDesc.TextWrapped = true
dungeonDesc.TextYAlignment = Enum.TextYAlignment.Top

local enterButton = Instance.new("TextButton")
enterButton.Size = UDim2.fromOffset(296, 34)
enterButton.Position = UDim2.fromOffset(12, 302)
enterButton.BackgroundColor3 = Color3.fromRGB(32, 27, 23)
enterButton.BackgroundTransparency = 0.15
enterButton.Text = "ENTER DUNGEON"
enterButton.TextColor3 = GOLD
enterButton.Font = Enum.Font.GothamBold
enterButton.TextSize = 13
enterButton.BorderSizePixel = 0
enterButton.Parent = dungeonPanel
corner(enterButton, 8)
stroke(enterButton, GOLD, 1.2)

makeLabel(dungeonPanel, "easier", UDim2.fromOffset(40, 14), UDim2.fromOffset(8, 402), 10, MUTED)
makeLabel(dungeonPanel, "harder", UDim2.fromOffset(40, 14), UDim2.new(1, -48, 0, 402), 10, MUTED)

-- difficulty selector: whole-server, lobby only, server refuses mid-run
makeLabel(dungeonPanel, "DIFFICULTY", UDim2.new(1, -24, 0, 16), UDim2.fromOffset(12, 340), 11, MUTED)
local difficultyButtons = {}
for i, mode in ipairs(GameConfig.Difficulties) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(70, 26)
	btn.Position = UDim2.fromOffset(12 + (i - 1) * 74, 358)
	btn.BackgroundColor3 = Color3.fromRGB(32, 27, 23)
	btn.BackgroundTransparency = 0.3
	btn.Text = mode.name
	btn.TextColor3 = mode.color
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.Parent = dungeonPanel
	corner(btn, 7)
	local btnStroke = stroke(btn, MUTED, 1.1)
	btn.Activated:Connect(function()
		playSfx("ui")
		SelectDifficultyRemote:FireServer(mode.id)
	end)
	difficultyButtons[#difficultyButtons + 1] = { button = btn, stroke = btnStroke, id = mode.id }
end

local dungeonIndex = 1
local lastState = nil
local shownIconId = nil

local function dungeonSelected()
	return GameConfig.Dungeons[dungeonIndex]
end

local function dungeonUnlocked(dungeon, cleared)
	if not dungeon.requires then
		return true
	end
	for _, clearedId in ipairs(cleared or {}) do
		if clearedId == dungeon.requires then
			return true
		end
	end
	return false
end

local function showDungeonIcon(dungeon)
	if shownIconId == dungeon.id then
		return
	end
	shownIconId = dungeon.id
	for _, child in ipairs(dungeonIconHolder:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	makeCastleIcon(dungeonIconHolder, DUNGEON_ICONS[dungeon.id] or DEFAULT_ICON)
end

local function refreshDungeonPanel()
	local state = lastState or {}
	local dungeon = dungeonSelected()
	if not dungeon then
		return
	end
	local cleared = state.cleared or {}
	local total = #GameConfig.Dungeons
	local unlocked = dungeonUnlocked(dungeon, cleared)
	local active = (state.dungeon or GameConfig.DefaultDungeon) == dungeon.id

	dungeonName.Text = string.upper(dungeon.name)
	dungeonIndexLabel.Text = dungeonIndex .. " / " .. total
	local rule = dungeon.rule
	if rule then
		dungeonDesc.Text = (dungeon.desc or "") .. "\nRULE - " .. rule.name .. ": " .. rule.text
	else
		dungeonDesc.Text = dungeon.desc or ""
	end
	leftArrow.TextTransparency = dungeonIndex > 1 and 0 or 0.7
	rightArrow.TextTransparency = dungeonIndex < total and 0 or 0.7

	if not unlocked then
		local required = dungeon.requires or ""
		for _, other in ipairs(GameConfig.Dungeons) do
			if other.id == dungeon.requires then
				required = string.upper(other.name)
			end
		end
		dungeonBadge.Text = "LOCKED"
		dungeonBadge.TextColor3 = MUTED
		enterButton.Text = "LOCKED - CLEAR " .. required .. " FIRST"
		enterButton.TextColor3 = MUTED
	elseif active then
		dungeonBadge.Text = "ACTIVE"
		dungeonBadge.TextColor3 = GREEN
		enterButton.Text = "CURRENT DUNGEON"
		enterButton.TextColor3 = GREEN
	else
		dungeonBadge.Text = "READY"
		dungeonBadge.TextColor3 = GOLD
		enterButton.Text = "ENTER THIS DUNGEON"
		enterButton.TextColor3 = GOLD
	end

	showDungeonIcon(dungeon)
end

leftArrow.Activated:Connect(function()
	playSfx("ui")
	if dungeonIndex > 1 then
		dungeonIndex = dungeonIndex - 1
		refreshDungeonPanel()
	end
end)

rightArrow.Activated:Connect(function()
	playSfx("ui")
	if dungeonIndex < #GameConfig.Dungeons then
		dungeonIndex = dungeonIndex + 1
		refreshDungeonPanel()
	end
end)

enterButton.Activated:Connect(function()
	playSfx("ui")
	local dungeon = dungeonSelected()
	if dungeon then
		-- the server re-checks the unlock chain and answers with a toast if it refuses
		SelectDungeonRemote:FireServer(dungeon.id)
	end
end)

dungeonButton.Activated:Connect(function()
	dungeonPanel.Visible = not dungeonPanel.Visible
	if dungeonPanel.Visible then
		refreshDungeonPanel()
	end
end)

-- crosshair: a chevron (two bars), drawn rather than an image so it stays crisp
local crosshair = Instance.new("Frame")
crosshair.Size = UDim2.fromOffset(20, 16)
crosshair.BackgroundTransparency = 1
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Parent = gui

for index, rotation in ipairs({ 40, -40 }) do
	local bar = Instance.new("Frame")
	bar.Size = UDim2.fromOffset(3, 12)
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromOffset(index == 1 and 5 or 15, 8)
	bar.Rotation = rotation
	bar.BackgroundColor3 = PARCHMENT
	bar.BackgroundTransparency = 0.05
	bar.BorderSizePixel = 0
	bar.Parent = crosshair
	corner(bar, 2)
	local barStroke = Instance.new("UIStroke")
	barStroke.Color = Color3.fromRGB(20, 16, 14)
	barStroke.Thickness = 1
	barStroke.Transparency = 0.35
	barStroke.Parent = bar
end

-- toast
local toast = makeLabel(gui, "", UDim2.fromOffset(820, 64), UDim2.new(0.5, 0, 0.26, 0), 30, GOLD, Enum.Font.Antique)
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.TextTransparency = 1

-- secret code entry: press ; to open a single-line box, type, Enter. Nothing is shown
-- until the server accepts it, so a wrong code looks like nothing happened.
local secretBox = Instance.new("TextBox")
secretBox.Size = UDim2.fromOffset(300, 36)
secretBox.AnchorPoint = Vector2.new(0.5, 1)
secretBox.Position = UDim2.new(0.5, 0, 1, -150)
secretBox.BackgroundColor3 = STONE
secretBox.BackgroundTransparency = 0.05
secretBox.BorderSizePixel = 0
secretBox.Text = ""
secretBox.PlaceholderText = "enter code"
secretBox.PlaceholderColor3 = MUTED
secretBox.TextColor3 = PARCHMENT
secretBox.Font = Enum.Font.GothamBold
secretBox.TextSize = 15
secretBox.ClearTextOnFocus = false
secretBox.Visible = false
secretBox.Parent = gui
secretBox.ZIndex = 40
corner(secretBox, 8)
stroke(secretBox, GOLD, 1.4)

local function closeSecretBox()
	secretBox.Text = ""
	secretBox.Visible = false
end

secretBox.FocusLost:Connect(function(enterPressed)
	local typed = secretBox.Text
	closeSecretBox()
	if enterPressed and typed ~= "" then
		SecretCodeRemote:FireServer(typed)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Semicolon and not secretBox.Visible then
		secretBox.Visible = true
		secretBox.Text = ""
		secretBox:CaptureFocus()
	elseif input.KeyCode == Enum.KeyCode.Escape and secretBox.Visible then
		closeSecretBox()
	end
end)

-- damage flash
local flash = makeFrame(gui, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Color3.fromRGB(190, 30, 30), 1)
flash.ZIndex = 30

-- down overlay
local downPanel = makeFrame(gui, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Color3.fromRGB(8, 5, 5), 0.45)
downPanel.Visible = false
downPanel.ZIndex = 32
local downTitle = makeLabel(downPanel, "YOU FELL", UDim2.fromOffset(700, 70), UDim2.new(0.5, 0, 0.42, 0), 54, RED, Enum.Font.Antique)
downTitle.AnchorPoint = Vector2.new(0.5, 0.5)
downTitle.ZIndex = 33
local downSub = makeLabel(downPanel, "rising again...", UDim2.fromOffset(700, 40), UDim2.new(0.5, 0, 0.5, 30), 22, PARCHMENT)
downSub.AnchorPoint = Vector2.new(0.5, 0)
downSub.ZIndex = 33

-- upgrade cards
local cardsOverlay = makeFrame(gui, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Color3.fromRGB(8, 6, 5), 0.35)
cardsOverlay.Visible = false
cardsOverlay.Active = true
cardsOverlay.ZIndex = 40
local cardsTitle = makeLabel(cardsOverlay, "CHOOSE YOUR BOON", UDim2.fromOffset(900, 54), UDim2.new(0.5, 0, 0.14, 0), 40, GOLD, Enum.Font.Antique)
cardsTitle.AnchorPoint = Vector2.new(0.5, 0)
cardsTitle.ZIndex = 41
local cardsHint = makeLabel(cardsOverlay, "click a card, or press 1 / 2 / 3", UDim2.fromOffset(700, 24), UDim2.new(0.5, 0, 0.14, 58), 14, MUTED)
cardsHint.AnchorPoint = Vector2.new(0.5, 0)
cardsHint.ZIndex = 41

local cardRow = Instance.new("Frame")
cardRow.BackgroundTransparency = 1
cardRow.Size = UDim2.fromOffset(840, 300)
cardRow.AnchorPoint = Vector2.new(0.5, 0.5)
cardRow.Position = UDim2.new(0.5, 0, 0.5, 0)
cardRow.Parent = cardsOverlay
local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
rowLayout.Padding = UDim.new(0, 18)
rowLayout.Parent = cardRow

local cardsVisible = false
local currentOptions = {}

local function clearCards()
	for _, child in ipairs(cardRow:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
end

local function pickIndex(index)
	if not cardsVisible then
		return
	end
	local id = currentOptions[index]
	if not id then
		return
	end
	Pick:FireServer(id)
	cardsVisible = false
	cardsOverlay.Visible = false
	clearCards()
end

CardsRemote.OnClientEvent:Connect(function(ids)
	clearCards()
	currentOptions = ids or {}
	if #currentOptions == 0 then
		cardsVisible = false
		cardsOverlay.Visible = false
		return
	end

	cardsVisible = true
	cardsOverlay.Visible = true

	for index, id in ipairs(currentOptions) do
		local def = Upgrades.byId(id)
		if def then
			local card = Instance.new("TextButton")
			card.Size = UDim2.fromOffset(250, 290)
			card.LayoutOrder = index
			card.BackgroundColor3 = Color3.fromRGB(32, 26, 22)
			card.BackgroundTransparency = 0.05
			card.Text = ""
			card.AutoButtonColor = true
			card.BorderSizePixel = 0
			card.ZIndex = 42
			card.Parent = cardRow
			corner(card, 14)
			stroke(card, def.color, 2)

			local strip = makeFrame(card, UDim2.new(1, 0, 0, 8), UDim2.fromOffset(0, 0), def.color, 0.1, 6)
			strip.ZIndex = 43

			local indexLabel = makeLabel(card, tostring(index), UDim2.fromOffset(40, 40), UDim2.fromOffset(14, 16), 18, def.color, Enum.Font.GothamBold)
			indexLabel.TextXAlignment = Enum.TextXAlignment.Left
			indexLabel.ZIndex = 43

			local name = makeLabel(card, def.name, UDim2.new(1, -30, 0, 66), UDim2.fromOffset(15, 62), 23, def.color, Enum.Font.Antique)
			name.TextWrapped = true
			name.ZIndex = 43

			local desc = makeLabel(card, def.desc, UDim2.new(1, -40, 0, 110), UDim2.fromOffset(20, 136), 15, PARCHMENT)
			desc.TextWrapped = true
			desc.TextYAlignment = Enum.TextYAlignment.Top
			desc.ZIndex = 43

			local take = makeLabel(card, "TAKE IT", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 1, -36), 13, MUTED)
			take.ZIndex = 43

			card.Activated:Connect(function()
				pickIndex(index)
			end)
		end
	end
end)

ToastRemote.OnClientEvent:Connect(function(text)
	toast.Text = text
	toast.TextTransparency = 0
	toast.Position = UDim2.new(0.5, 0, 0.26, 10)
	TweenService:Create(toast, TweenInfo.new(0.25), {
		Position = UDim2.new(0.5, 0, 0.26, 0),
	}):Play()
	task.delay(2.4, function()
		TweenService:Create(toast, TweenInfo.new(0.5), {
			TextTransparency = 1,
		}):Play()
	end)
end)

FlashRemote.OnClientEvent:Connect(function()
	flash.BackgroundTransparency = 0.55
	TweenService:Create(flash, TweenInfo.new(0.4), {
		BackgroundTransparency = 1,
	}):Play()
end)

local lastState = nil
local stateTime = 0

StateRemote.OnClientEvent:Connect(function(state)
	lastState = state
	stateTime = os.clock()

	local signature = (state.classId or "Knight") .. "|" .. table.concat(state.owned or {}, ",")
	if signature ~= classSignature then
		classSignature = signature
		rebuildClassList(state)
	end

	applyClassUI(state.classId or "Knight")
	if currentClass == "Archer" then
		hint.Text = "Hold LMB to charge, release to shoot   -   CTRL sprint   -   E hunter's shot   -   Q arrow rain   -   R berserk   -   B weapon shop"
		swingButton.Text = "SHOOT"
	elseif currentClass == "Mage" then
		hint.Text = "Hold LMB to charge a spell, release to cast   -   CTRL sprint   -   E frost nova   -   Q meteor   -   R chain lightning   -   B weapon shop"
		swingButton.Text = "CAST"
	elseif currentClass == "Paladin" then
		hint.Text = "Greatsword combo   -   CTRL sprint   -   E rapid strikes   -   Q consecration   -   R aegis   -   B gear shop"
		swingButton.Text = "SLASH"
	elseif currentClass == "Soldier" then
		hint.Text = "Hold LMB to fire   -   CTRL sprint   -   E frag grenade   -   Q reinforcements   -   R airstrike   -   B gear shop"
		swingButton.Text = "FIRE"
	elseif currentClass == "Necromancer" then
		hint.Text = "Scythe combo   -   CTRL sprint   -   E scythe dash   -   Q soul harvest   -   R army of the dead   -   B gear shop"
		swingButton.Text = "SLASH"
	elseif currentClass == "Angelic" then
		hint.Text = "Greatsword combo   -   CTRL sprint   -   E divine judgement (executes)   -   Q ascension   -   R divine realm   -   B gear shop"
		swingButton.Text = "SLASH"
	else
		hint.Text = "LMB swing (3-hit combo)   -   CTRL sprint   -   E spin   -   Q slam   -   R rally   -   B gear shop"
		swingButton.Text = "SLASH"
	end

	roomLabel.Text = "ROOM " .. state.room .. " / " .. state.maxRooms
	if state.room == 0 then
		roomLabel.Text = "THE KEEP"
	elseif state.room > state.maxRooms then
		roomLabel.Text = "ABYSS " .. (state.room - state.maxRooms)
	end
	if state.phase == "Lobby" then
		phaseLabel.Text = "THE GATE OPENS IN " .. state.time .. "s"
	elseif state.phase == "Fight" then
		phaseLabel.Text = "FIGHT  -  " .. state.alive .. " / " .. state.total .. " STANDING"
	elseif state.phase == "Upgrade" then
		phaseLabel.Text = "CHOOSE A BOON  -  " .. state.time .. "s"
	elseif state.phase == "Victory" then
		phaseLabel.Text = "VICTORY"
	elseif state.phase == "Defeat" then
		phaseLabel.Text = "THE KEEP HAS FALLEN"
	end

	classesButton.Visible = state.phase ~= "Fight"
	titleButton.Visible = state.phase ~= "Fight"
	skinButton.Visible = state.phase ~= "Fight"
	crouchLabel.Visible = state.crouched == true

	do
		local ownedSet = {}
		for _, key in ipairs(state.skins or {}) do
			ownedSet[key] = true
		end
		local choices = state.skinChoice or {}
		for _, entry in ipairs(skinRows) do
			local owned = ownedSet[entry.key] == true
			local worn = choices[entry.tier.id] == entry.skin.id
			if skinRolling then
				-- the roll animation owns the row colours until it lands
			elseif worn then
				entry.row.Text = "  " .. string.upper(entry.tier.name) .. "  -  " .. entry.skin.name .. "   WORN"
				entry.row.TextColor3 = GOLD
				entry.row.BackgroundTransparency = 0.02
				entry.stroke.Color = GOLD
			elseif owned then
				entry.row.Text = "  " .. string.upper(entry.tier.name) .. "  -  " .. entry.skin.name .. "   OWNED"
				entry.row.TextColor3 = PARCHMENT
				entry.row.BackgroundTransparency = 0.15
				entry.stroke.Color = MUTED
			else
				entry.row.Text = "  " .. string.upper(entry.tier.name) .. "  -  " .. entry.skin.name .. "   " .. entry.skin.price .. " coins"
				entry.row.TextColor3 = MUTED
				entry.row.BackgroundTransparency = 0.45
				entry.stroke.Color = MUTED
			end
		end
	end

	for _, entry in ipairs(difficultyButtons) do
		local selected = state.difficulty == entry.id
		entry.stroke.Color = selected and GOLD or MUTED
		entry.stroke.Thickness = selected and 1.8 or 1.1
		entry.button.BackgroundTransparency = selected and 0.02 or 0.35
	end

	do
		local list = state.titles or {}
		for i, entry in ipairs(titleRows) do
			local title = list[i]
			if title then
				entry.row.Visible = true
				entry.row:SetAttribute("titleId", title.unlocked and title.id or nil)
				if not title.unlocked then
					entry.row.Text = "  " .. title.name .. "    -  LOCKED"
					entry.row.TextColor3 = MUTED
					entry.row.BackgroundTransparency = 0.5
					entry.stroke.Color = MUTED
				elseif state.title == title.name then
					entry.row.Text = "  " .. title.name .. "    -  WORN"
					entry.row.TextColor3 = GOLD
					entry.row.BackgroundTransparency = 0.05
					entry.stroke.Color = GOLD
				else
					entry.row.Text = "  " .. title.name
					entry.row.TextColor3 = PARCHMENT
					entry.row.BackgroundTransparency = 0.2
					entry.stroke.Color = MUTED
				end
			else
				entry.row.Visible = false
			end
		end
	end
	boardPanel.Visible = state.phase == "Lobby" or state.phase == "Defeat"
	boardMine.Text = "TITLE: " .. tostring(state.title or "-") .. "    BEST F" .. tostring(state.bestFloor or 0)
	do
		local parts = {}
		for _, dungeon in ipairs(GameConfig.Dungeons) do
			local count = state.clears and state.clears[dungeon.id] or 0
			parts[#parts + 1] = string.upper(dungeon.id) .. " " .. count .. "x"
		end
		boardClears.Text = table.concat(parts, "    ")
	end

	do
		local nextIn = state.nextRewardIn
		if state.dailyReady then
			boardRewards.Text = "DAILY REWARD READY"
			boardRewards.TextColor3 = GOLD
		elseif nextIn then
			local total = math.max(0, math.floor(nextIn))
			boardRewards.Text = string.format("NEXT BONUS IN %d:%02d", math.floor(total / 60), total % 60)
			boardRewards.TextColor3 = PARCHMENT
		else
			boardRewards.Text = "ALL PLAYTIME BONUSES CLAIMED"
			boardRewards.TextColor3 = MUTED
		end
	end

	local hp = math.max(0, math.floor(state.hp))
	local maxHp = state.maxHp > 0 and state.maxHp or 1
	hpText.Text = "HP " .. hp .. " / " .. maxHp
	hpBar.Size = UDim2.fromScale(math.clamp(state.hp / maxHp, 0, 1), 1)
	if state.hp / maxHp < 0.3 then
		hpBar.BackgroundColor3 = RED
	else
		hpBar.BackgroundColor3 = Color3.fromRGB(210, 70, 70)
	end

	swordLabel.Text = state.sword
	if state.classId == "Soldier" then
		local reloadLeft = state.reloadLeft or 0
		if reloadLeft > 0 then
			dmgLabel.Text = "RELOADING  " .. string.format("%.1f", reloadLeft) .. "s"
		else
			dmgLabel.Text = tostring(state.ammo or 0) .. " / " .. tostring(state.magSize or 30) .. " rounds"
		end
	else
		dmgLabel.Text = tostring(state.damage) .. " damage per swing"
	end
	coinLabel.Text = "COINS " .. tostring(state.coins or 0)
	scrapLabel.Text = "MONSTER " .. tostring(state.scrap or 0)

	passOwned = state.godly == true
	coinOwned = state.doubleCoins == true
	damageOwned = state.doubleDamage == true

	if passOwned then
		passButton.Text = "GODLY BUNDLE - OWNED"
		passButton.Rotation = 0
		passButton.Size = UDim2.fromOffset(PASS_BAR_WIDTH, PASS_BAR_HEIGHT)
		passButton.TextStrokeTransparency = 0.55
		passShine.Visible = false
		passTag.Visible = false
	else
		passButton.Text = "GODLY BUNDLE"
		passButton.TextStrokeTransparency = 0.2
		passShine.Visible = true
		passTag.Visible = true
	end

	coinPill.Text = coinOwned and "2x MONEY - OWNED" or "2x MONEY"
	damagePill.Text = damageOwned and "2x DAMAGE - OWNED" or "2x DAMAGE"

	-- boss rooms get the faster, darker pattern; the crypt gets stone-hall reverb
	musicMode = (state.phase == "Fight" and (state.room or 0) >= (state.maxRooms or 10)) and "boss" or "explore"
	local wantReverb = (state.dungeon == "crypt") and Enum.ReverbType.Cave or Enum.ReverbType.NoReverb
	if currentReverb ~= wantReverb then
		currentReverb = wantReverb
		SoundService.AmbientReverb = wantReverb
	end

	gearCoins.Text = "MONSTER " .. tostring(state.scrap or 0)

	lastState = state
	if not dungeonPanel.Visible then
		-- follow whatever the server has selected, but never fight the player mid-browse
		local activeId = state.dungeon or GameConfig.DefaultDungeon
		for index, dungeon in ipairs(GameConfig.Dungeons) do
			if dungeon.id == activeId then
				dungeonIndex = index
				break
			end
		end
	end
	refreshDungeonPanel()

	local combo = state.combo or 0
	if comboVisible and combo >= 2 then
		if combo >= 20 then
			comboLabel.Text = "COMBO 20x   -   1.5x DAMAGE"
			comboLabel.TextColor3 = Color3.fromRGB(255, 215, 90)
		else
			comboLabel.Text = "COMBO " .. combo .. "x"
			comboLabel.TextColor3 = Color3.fromRGB(255, 190, 120)
		end
		comboLabel.TextTransparency = 0.08
	else
		comboLabel.TextTransparency = 1
	end

	for tier, entry in pairs(weaponRows) do
		local price = GameConfig.SwordPrices[tier] or 0
		if (state.tier or 1) >= tier then
			entry.sub.Text = "OWNED"
			entry.row.BackgroundTransparency = 0.45
			entry.border.Color = GREEN
		else
			local affordable = (state.scrap or 0) >= price
			entry.sub.Text = tostring(price) .. " monster coins"
			entry.row.BackgroundTransparency = affordable and 0.1 or 0.45
			entry.border.Color = affordable and GOLD or MUTED
		end
	end

	if #state.upgrades > 0 then
		boonsLabel.Text = table.concat(state.upgrades, "  -  ")
	else
		boonsLabel.Text = "No boons yet"
	end

	if state.bossMax > 0 then
		bossPanel.Visible = true
		bossName.Text = state.bossName or "BOSS"
		bossBar.Size = UDim2.fromScale(math.clamp(state.bossHP / state.bossMax, 0, 1), 1)
	else
		bossPanel.Visible = false
	end

	if state.down then
		downPanel.Visible = true
		downSub.Text = "rising again in " .. state.reviveIn .. "s"
	else
		downPanel.Visible = false
	end
end)

local shopOpen = false
local holdFire = false
local lastFire = 0
local charging = false
local chargeStart = 0

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or shopOpen then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		if isChargedClass(currentClass) then
			charging = true
			chargeStart = os.clock()
		else
			holdFire = true
		end
	elseif input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then
		Action:FireServer("dash", aimDir())
	elseif input.KeyCode == Enum.KeyCode.S then
		-- holding S crouches: slower, lower, and silent to anything hunting by sound
		Action:FireServer("crouch", nil, 1)
	elseif input.KeyCode == Enum.KeyCode.Space then
		Action:FireServer("doublejump")
	elseif input.KeyCode == Enum.KeyCode.E then
		local entry = abilityUI[2]
		if entry then
			Action:FireServer(entry.action, entry.action == "hunter" and aimDir() or nil)
		end
	elseif input.KeyCode == Enum.KeyCode.Q then
		local entry = abilityUI[3]
		if entry then
			Action:FireServer(entry.action)
		end
	elseif input.KeyCode == Enum.KeyCode.R then
		local entry = abilityUI[4]
		if entry then
			Action:FireServer(entry.action)
		end
	elseif input.KeyCode == Enum.KeyCode.One then
		pickIndex(1)
	elseif input.KeyCode == Enum.KeyCode.Two then
		pickIndex(2)
	elseif input.KeyCode == Enum.KeyCode.Three then
		pickIndex(3)
	elseif input.KeyCode == Enum.KeyCode.B then
		gearPanel.Visible = not gearPanel.Visible
	elseif input.KeyCode == Enum.KeyCode.C then
		classPanel.Visible = not classPanel.Visible
	elseif input.KeyCode == Enum.KeyCode.X then
		toggleShiftLock()
	elseif input.KeyCode == Enum.KeyCode.M then
		dungeonPanel.Visible = not dungeonPanel.Visible
	elseif input.KeyCode == Enum.KeyCode.Y then
		titlePanel.Visible = not titlePanel.Visible
	elseif input.KeyCode == Enum.KeyCode.K then
		skinPanel.Visible = not skinPanel.Visible
	elseif input.KeyCode == Enum.KeyCode.T then
		Action:FireServer("reload", nil)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.S then
		Action:FireServer("crouch", nil, 0)
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holdFire = false
		if charging then
			charging = false
			local charge = math.clamp((os.clock() - chargeStart) / 1.1, 0, 1)
			Action:FireServer("shoot", aimDir(), charge)
		end
	end
end)

UserInputService.TouchTapInWorld:Connect(function(position, processed)
	if processed or cardsVisible or shopOpen then
		return
	end
	Action:FireServer("swing", nil)
end)

player.CharacterAdded:Connect(function(character)
	mouse.TargetFilter = character
end)
if player.Character then
	mouse.TargetFilter = player.Character
end

if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
	crosshair.Visible = false
	hint.Visible = false
	uiScale.Scale = 1
	left.Position = UDim2.new(0, 16, 0, 56)
end

RunService.RenderStepped:Connect(function(dt)
	local location = UserInputService:GetMouseLocation()
	crosshair.Position = UDim2.fromOffset(location.X, location.Y)

	-- shift lock: hold the mouse at the centre unless a panel is open
	local shopPanel = playerGui:FindFirstChild("RustToGodlyShop")
	local panelOpen = (shopPanel and shopPanel.Enabled)
		or gearPanel.Visible
		or classPanel.Visible
		or settingsPanel.Visible
		or dungeonPanel.Visible
		or cardsVisible

	if shiftLockOn and not panelOpen then
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
	elseif UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end

	local now = os.clock()
	-- the rifle is rate limited to 0.16s server side, so match that instead of spamming
	-- requests that get thrown away; every other class swings on the faster 0.07s tick
	local fireInterval = (currentClass == "Soldier") and 0.16 or 0.07
	if holdFire and not cardsVisible and not shopOpen and now - lastFire > fireInterval then
		lastFire = now
		Action:FireServer("swing", aimDir())
	end

	if lastState then
		local elapsed = now - stateTime
		for _, entry in pairs(abilityUI) do
			local remaining = math.max(0, (lastState.cool[entry.cdKey] or 0) - elapsed)
			if remaining > 0.05 then
				entry.cd.Text = string.format("%.1f", remaining)
				entry.cd.TextTransparency = 0.05
				entry.button.BackgroundTransparency = 0.55
			else
				entry.cd.Text = ""
				entry.button.BackgroundTransparency = 0.15
			end
		end
	end
end)

-- ================================ CLASS CHEST ================================
local ShopClasses = require(ReplicatedStorage:WaitForChild("Classes"))
local ShopState = remotes:WaitForChild("ShopState")
local ShopRoll = remotes:WaitForChild("ShopRoll")
local ShopResult = remotes:WaitForChild("ShopResult")
local ShopEquip = remotes:WaitForChild("ShopEquip")

local shopGui = Instance.new("ScreenGui")
shopGui.Name = "RustToGodlyShop"
shopGui.ResetOnSpawn = false
shopGui.IgnoreGuiInset = true
shopGui.DisplayOrder = 45
shopGui.Enabled = false
shopGui.Parent = playerGui

local shopBackdrop = makeFrame(shopGui, UDim2.fromScale(1, 1), UDim2.fromOffset(0, 0), Color3.fromRGB(8, 6, 5), 0.3)
shopBackdrop.Active = true

local shopWindow = makeFrame(shopBackdrop, UDim2.fromOffset(760, 540), UDim2.new(0.5, 0, 0.5, 0), STONE, 0.04, 14)
shopWindow.AnchorPoint = Vector2.new(0.5, 0.5)
stroke(shopWindow, GOLD, 1.6)

makeLabel(shopWindow, "CLASS CHEST", UDim2.new(1, -60, 0, 34), UDim2.fromOffset(20, 12), 28, GOLD, Enum.Font.Antique)

local closeButton = Instance.new("TextButton")
closeButton.Size = UDim2.fromOffset(34, 34)
closeButton.Position = UDim2.new(1, -46, 0, 12)
closeButton.BackgroundColor3 = Color3.fromRGB(48, 34, 30)
closeButton.Text = "X"
closeButton.TextColor3 = PARCHMENT
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 16
closeButton.BorderSizePixel = 0
closeButton.Parent = shopWindow
corner(closeButton, 8)

local reelWindow = makeFrame(shopWindow, UDim2.fromOffset(700, 150), UDim2.new(0.5, 0, 0, 62), Color3.fromRGB(14, 12, 10), 0.05, 10)
reelWindow.AnchorPoint = Vector2.new(0.5, 0)
reelWindow.ClipsDescendants = true

local reelRow = Instance.new("Frame")
reelRow.Name = "ReelRow"
reelRow.BackgroundTransparency = 1
reelRow.Size = UDim2.fromOffset(7600, 150)
reelRow.Position = UDim2.fromOffset(0, 0)
reelRow.Parent = reelWindow

local highlight = makeFrame(reelWindow, UDim2.fromOffset(154, 150), UDim2.fromOffset(273, 0), GOLD, 1, 8)
stroke(highlight, GOLD, 2)

local resultLabel = makeLabel(shopWindow, "Pull the lever for a class", UDim2.new(1, -40, 0, 28), UDim2.new(0, 20, 0, 220), 18, PARCHMENT, Enum.Font.Antique)
local oddsLabel = makeLabel(shopWindow, ShopClasses.oddsText(), UDim2.new(1, -40, 0, 16), UDim2.new(0, 20, 0, 250), 11, MUTED)

local rollButton = Instance.new("TextButton")
rollButton.Size = UDim2.fromOffset(250, 52)
rollButton.Position = UDim2.new(0.5, -125, 0, 276)
rollButton.BackgroundColor3 = Color3.fromRGB(58, 44, 28)
rollButton.BackgroundTransparency = 0.1
rollButton.Text = "ROLL"
rollButton.TextColor3 = GOLD
rollButton.Font = Enum.Font.Antique
rollButton.TextSize = 22
rollButton.BorderSizePixel = 0
rollButton.Parent = shopWindow
corner(rollButton, 10)
stroke(rollButton, GOLD, 1.6)

local coinText = makeLabel(shopWindow, "COINS 0", UDim2.fromOffset(160, 24), UDim2.new(0.5, 140, 0, 290), 14, GOLD, Enum.Font.GothamBold)
coinText.TextXAlignment = Enum.TextXAlignment.Left

local chipsFrame = Instance.new("Frame")
chipsFrame.BackgroundTransparency = 1
chipsFrame.Size = UDim2.fromOffset(698, 120)
chipsFrame.Position = UDim2.new(0.5, -349, 0, 344)
chipsFrame.Parent = shopWindow

local CHIP_ORDER = { "Knight", "Archer", "Mage", "Paladin", "Necromancer" }
local REEL_STEP = 160
local REEL_TILE = 150
local REEL_WINDOW = 700
local WIN_INDEX = 33
local TILE_COUNT = 44

local spinning = false
local lastPayload = nil

local function ownedBy(payload, id)
	if id == "Knight" then
		return true
	end
	for _, ownedId in ipairs(payload.owned or {}) do
		if ownedId == id then
			return true
		end
	end
	return false
end

local function buildChips(payload)
	for _, child in ipairs(chipsFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	for index, id in ipairs(CHIP_ORDER) do
		local def = ShopClasses.get(id)
		local owned = ownedBy(payload, id)
		local equipped = (payload.equipped or "Knight") == id

		local chip = Instance.new("TextButton")
		chip.Size = UDim2.fromOffset(130, 112)
		chip.Position = UDim2.fromOffset((index - 1) * 142, 0)
		chip.BackgroundColor3 = Color3.fromRGB(30, 25, 21)
		chip.BackgroundTransparency = owned and 0.05 or 0.45
		chip.Text = ""
		chip.BorderSizePixel = 0
		chip.Parent = chipsFrame
		corner(chip, 10)
		stroke(chip, def.color, equipped and 2.4 or 1)

		local name = makeLabel(chip, def.name, UDim2.new(1, -12, 0, 24), UDim2.fromOffset(6, 8), 16, owned and def.color or MUTED, Enum.Font.Antique)
		local rarity = makeLabel(chip, def.rarity, UDim2.new(1, -12, 0, 16), UDim2.fromOffset(6, 34), 10, MUTED)
		local desc = makeLabel(chip, def.desc, UDim2.new(1, -16, 0, 46), UDim2.fromOffset(8, 52), 10, PARCHMENT)
		desc.TextWrapped = true
		desc.TextYAlignment = Enum.TextYAlignment.Top

		local status = "LOCKED"
		if equipped then
			status = "EQUIPPED"
		elseif owned then
			status = "TAP TO EQUIP"
		end
		local statusLabel = makeLabel(chip, status, UDim2.new(1, -12, 0, 14), UDim2.new(0, 6, 1, -20), 10, equipped and GREEN or MUTED)

		chip.Activated:Connect(function()
			if owned and not equipped then
				ShopEquip:FireServer(id)
			end
		end)
	end
end

local function updateShop(payload)
	lastPayload = payload
	coinText.Text = "COINS " .. tostring(payload.coins or 0)
	if (payload.freeRolls or 0) > 0 then
		rollButton.Text = spinning and "SPINNING..." or ("ROLL  -  FREE (" .. payload.freeRolls .. ")")
		rollButton.BackgroundTransparency = 0.1
	else
		rollButton.Text = spinning and "SPINNING..." or ("ROLL  -  " .. tostring(payload.cost) .. " coins")
		rollButton.BackgroundTransparency = ((payload.coins or 0) >= (payload.cost or 0)) and 0.1 or 0.5
	end
	buildChips(payload)
end

local function reelXFor(index)
	return REEL_WINDOW / 2 - ((index - 1) * REEL_STEP + REEL_TILE / 2)
end

local function buildReel(winnerId)
	for _, child in ipairs(reelRow:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	local pattern = {}
	for i = 1, TILE_COUNT do
		pattern[i] = ShopClasses.rollable[((i - 1) % #ShopClasses.rollable) + 1]
	end
	pattern[WIN_INDEX] = winnerId

	for i = 1, TILE_COUNT do
		local def = ShopClasses.get(pattern[i])
		if def then
			local tile = Instance.new("TextButton")
			tile.Size = UDim2.fromOffset(REEL_TILE, REEL_TILE)
			tile.Position = UDim2.fromOffset((i - 1) * REEL_STEP, 0)
			tile.BackgroundColor3 = Color3.fromRGB(26, 22, 19)
			tile.BackgroundTransparency = 0.05
			tile.Text = ""
			tile.BorderSizePixel = 0
			tile.Parent = reelRow
			corner(tile, 10)
			stroke(tile, def.color, 1.4)
			makeLabel(tile, def.name, UDim2.new(1, -12, 0, 60), UDim2.fromOffset(6, 44), 16, def.color, Enum.Font.Antique)
			makeLabel(tile, def.rarity, UDim2.new(1, -12, 0, 16), UDim2.new(0, 6, 1, -26), 10, MUTED)
		end
	end
end

local function spinTo(winnerId, onDone)
	buildReel(winnerId)
	local endX = reelXFor(WIN_INDEX)
	local startX = endX - REEL_STEP * 12
	reelRow.Position = UDim2.fromOffset(startX, 0)
	spinning = true

	local tween = TweenService:Create(reelRow, TweenInfo.new(2.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(endX, 0),
	})
	tween.Completed:Connect(function()
		spinning = false
		if onDone then
			onDone()
		end
	end)
	tween:Play()
end

closeButton.Activated:Connect(function()
	shopGui.Enabled = false
	shopOpen = false
end)

rollButton.Activated:Connect(function()
	if spinning then
		return
	end
	ShopRoll:FireServer()
end)

ShopState.OnClientEvent:Connect(function(payload)
	if suppressShopOpen then
		suppressShopOpen = false
		updateShop(payload)
		return
	end
	shopOpen = true
	shopGui.Enabled = true
	updateShop(payload)
end)

ShopResult.OnClientEvent:Connect(function(result)
	if not result.ok then
		resultLabel.Text = result.reason or "Not enough coins"
		resultLabel.TextColor3 = RED
		return
	end

	resultLabel.Text = "SPINNING..."
	resultLabel.TextColor3 = PARCHMENT

	spinTo(result.classId, function()
		local def = ShopClasses.get(result.classId)
		if result.isNew then
			resultLabel.Text = "NEW CLASS: " .. string.upper(def.name)
			resultLabel.TextColor3 = def.color
		else
			resultLabel.Text = string.upper(def.name) .. " (owned)  +" .. tostring(result.refund) .. " coins back"
			resultLabel.TextColor3 = MUTED
		end
		updateShop(result.payload)
	end)
end)

UserInputService.InputBegan:Connect(function(input)
	if shopOpen and input.KeyCode == Enum.KeyCode.Escape then
		shopGui.Enabled = false
		shopOpen = false
	end
end)

-- RUST TO GODLY - run flow: lobby, 5 rooms, upgrades, boss, victory, repeat.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Upgrades = require(ReplicatedStorage:WaitForChild("Upgrades"))
local World = require(script.Parent.World)
local Enemies = require(script.Parent.Enemies)
local Swords = require(script.Parent.Swords)
local Fighters = require(script.Parent.Fighters)
local PlayerData = require(script.Parent.PlayerData)
local Shots = require(script.Parent.Shots)
local Servants = require(script.Parent.Servants)
local Classes = require(ReplicatedStorage:WaitForChild("Classes"))

Players.CharacterAutoLoads = false

local arena = World.build(Config.DefaultDungeon)
Config.ActiveRule = Config.dungeon(Config.DefaultDungeon).rule

-- Tell the developer (not the player) which passes are still unset, once, in Output.
do
	local missing = {}
	if (Config.GodlyGamePassID or 0) <= 0 then
		table.insert(missing, "Godly Bundle")
	end
	if (Config.GamePassClassID or 0) <= 0 then
		table.insert(missing, "Angelic class pass")
	end
	if (Config.CoinPassID or 0) <= 0 then
		table.insert(missing, "2x Money")
	end
	if (Config.DamagePassID or 0) <= 0 then
		table.insert(missing, "2x Damage")
	end
	if #missing > 0 then
		print("[RUST TO GODLY] Passes not on sale yet: " .. table.concat(missing, ", ") .. " - paste their ids into Config.lua")
	end
end
World.buildLobby()
Enemies.init(workspace)
Shots.init(workspace)
Servants.init(workspace)

local remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local function makeRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local Action = makeRemote("Action")
local Pick = makeRemote("Pick")
local State = makeRemote("State")
local Toast = makeRemote("Toast")
local Flash = makeRemote("Flash")
local Cards = makeRemote("Cards")
local ShopState = makeRemote("ShopState")
local ShopOpen = makeRemote("ShopOpen")
local ShopRoll = makeRemote("ShopRoll")
local ShopResult = makeRemote("ShopResult")
local ShopEquip = makeRemote("ShopEquip")
local BuySword = makeRemote("BuySword")
local SelectDungeon = makeRemote("SelectDungeon")
local SelectDifficulty = makeRemote("SelectDifficulty")
local BuySkin = makeRemote("BuySkin")
local SkinRoll = makeRemote("SkinRoll")
local SkinResult = makeRemote("SkinResult")
local BuyPass = makeRemote("BuyPass")
local Sfx = makeRemote("Sfx")
local SecretCode = makeRemote("SecretCode")
local Leaderboard = makeRemote("Leaderboard")
local Hit = makeRemote("Hit")
local PickTitle = makeRemote("PickTitle")

-- ---------------------------- the abyss ----------------------------
-- Deepest-floor board. OrderedDataStore has no display names, so each key carries
-- the name: "Name:UserId" and the value is the floor.
local boardStore = nil
pcall(function()
	boardStore = DataStoreService:GetOrderedDataStore("RustToGodlyAbyss_v1")
end)
local boardTop = {}

local function isBossRoom(roomNumber)
	if roomNumber < Config.MaxRooms then
		return false
	end
	local per = Config.Endless.roomsPerBoss or 5
	return (roomNumber - Config.MaxRooms) % per == 0
end

local function isAbyssRoom(roomNumber)
	return Config.Endless.enabled and roomNumber > Config.MaxRooms
end

local function floorOf(roomNumber)
	return math.max(0, roomNumber - Config.MaxRooms)
end

local function refreshBoard()
	if not boardStore then
		return
	end
	local ok, pages = pcall(function()
		return boardStore:GetSortedAsync(false, 10)
	end)
	if not ok or not pages then
		return
	end
	local list = {}
	for _, entry in ipairs(pages:GetCurrentPage()) do
		local key = tostring(entry.key)
		list[#list + 1] = { name = key:match("^(.-):") or key, floor = entry.value }
	end
	boardTop = list
	Leaderboard:FireAllClients(list)
end

local function recordAbyssRun(player, floor)
	if floor <= 0 then
		return
	end
	-- Only write when it is actually a new personal best, otherwise a shallow run
	-- would overwrite a deep one on the board.
	if not PlayerData.recordFloor(player, floor) then
		return
	end
	if not boardStore then
		return
	end
	pcall(function()
		boardStore:SetAsync(player.Name .. ":" .. player.UserId, floor)
	end)
end

-- ---------------------------- titles ----------------------------
-- A visible ladder: the best unlocked title is worn automatically above the head.
local shownTitle = {}

local function titleUnlocked(player, title)
	local data = PlayerData.get(player)
	local unlocked = false
	if title.floor then
		unlocked = (data and (data.bestFloor or 0) or 0) >= title.floor
	end
	if title.clear and PlayerData.hasCleared(player, title.clear) then
		unlocked = true
	end
	if title.clears then
		local need = title.clears.times or 1
		unlocked = unlocked or PlayerData.clearCount(player, title.clears.id) >= need
	end
	if title.item and PlayerData.owns(player, title.item) then
		unlocked = true
	end
	return unlocked
end

local function equippedTitle(player)
	local data = PlayerData.get(player)
	-- a title they picked wins, as long as they still qualify for it
	local chosen = data and data.title
	if chosen and chosen ~= "" then
		for _, title in ipairs(Config.Titles) do
			if title.id == chosen and titleUnlocked(player, title) then
				return title
			end
		end
	end

	local best = Config.Titles[1]
	for _, title in ipairs(Config.Titles) do
		if titleUnlocked(player, title) and (title.rank or 0) >= (best.rank or 0) then
			best = title
		end
	end
	return best
end

local function applyTitleTag(player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	if not head then
		return nil
	end
	local existing = head:FindFirstChild("TitleTag")
	if existing then
		existing:Destroy()
	end

	local title = equippedTitle(player)
	local gui = Instance.new("BillboardGui")
	gui.Name = "TitleTag"
	gui.Size = UDim2.fromOffset(230, 44)
	gui.StudsOffset = Vector3.new(0, 1.5, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 120
	gui.Parent = head

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = title.color or Color3.fromRGB(255, 220, 120)
	label.TextStrokeTransparency = 0.25
	label.Text = title.name
	label.Parent = gui

	return title
end

local function refreshTitle(player, announce)
	local title = applyTitleTag(player)
	if not title then
		return
	end
	local previous = shownTitle[player]
	if announce and previous and previous ~= title.id then
		Toast:FireClient(player, "NEW TITLE: " .. title.name)
	end
	shownTitle[player] = title.id
end

-- Choosing a title from the list. Validated here so a client cannot wear one it
-- has not earned.
-- ---------------------------- the secret ----------------------------
-- A key hidden against the lobby wall, and the castle gate it opens. The clue
-- ("ESCAPE THE CASTLE") is painted on the back of the notice board.
local keyHolders = {}

local function hookLobbySecrets()
	local secrets = World.lobbySecrets()
	if not secrets then
		return
	end

	if secrets.keyClick then
		secrets.keyClick.MouseClick:Connect(function(player)
			if keyHolders[player] then
				Toast:FireClient(player, "You already have the key.")
				return
			end
			keyHolders[player] = true
			Toast:FireClient(player, "AN OLD BRASS KEY.  The gate at the far end of the hall might take it.")
		end)
	end

	if secrets.gatePrompt then
		secrets.gatePrompt.Triggered:Connect(function(player)
			local already = PlayerData.get(player) and PlayerData.owns(player, "matrix")
			if not already then
				if not keyHolders[player] then
					Toast:FireClient(player, "LOCKED.  Something in this hall must open it.")
					return
				end
				if not Config.secretOpen() then
					World.openLobbyGate()
					Toast:FireClient(player, "THE GATE OPENS.  Whatever it guarded is long gone.")
					return
				end
				PlayerData.grant(player, "matrix")
				local total = PlayerData.addCoins(player, Config.Secret.keyCoins or 1000)
				PlayerData.save(player)
				World.openLobbyGate()
				refreshTitle(player, true)
				Toast:FireClient(player, "THE GATE OPENS.  ESCAPE THE CASTLE.")
				Toast:FireClient(player, "+" .. (Config.Secret.keyCoins or 1000) .. " coins   (you have " .. total .. ")")
				Toast:FireClient(player, "NEW TITLE: THE MATRIX")
				return
			end
			World.openLobbyGate()
			Toast:FireClient(player, "THE GATE STANDS OPEN.")
		end)
	end
end

hookLobbySecrets()

Fighters.init({ Flash = Flash, Toast = Toast, Sfx = Sfx })

-- one place to fire a sound: everyone, one player, or a point in the world
local function sfx(eventName, position, player)
	if player then
		if position then
			Sfx:FireClient(player, eventName, position)
		else
			Sfx:FireClient(player, eventName)
		end
	elseif position then
		Sfx:FireAllClients(eventName, position)
	else
		Sfx:FireAllClients(eventName)
	end
end

local function playerPos(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root.Position or nil
end

local rng = Random.new(9001)

local phase = "Lobby"
local timeLeft = Config.LobbyTime
local room = 0
local currentDungeon = Config.DefaultDungeon
local queue = {}
local queueIndex = 1
local queueElapsed = 0
local upgradeOptions = {}
local upgradePicked = {}
local actionLog = {}

local function pickKind(roomNumber, roll)
	-- the dungeon owns the roster: see Config.DungeonMix
	return Config.enemyKind(currentDungeon, roomNumber, roll)
end

local function buildQueue(roomNumber)
	local list = {}
	if isBossRoom(roomNumber) then
		local dungeon = Config.dungeon(currentDungeon)
		list[#list + 1] = { kind = dungeon.bossKind or "Boss", delay = 2.5 }
		return list
	end
	local count = math.floor(Config.roomEnemyCount(roomNumber) * (Config.ActiveDifficulty and Config.ActiveDifficulty.count or 1) + 0.5)
	for i = 1, count do
		list[#list + 1] = { kind = pickKind(roomNumber, rng:NextNumber()), delay = 1 + i * 0.55 }
	end
	return list
end

local function gatherTargets()
	local targets = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local root = character:FindFirstChild("HumanoidRootPart")
			if humanoid and root and humanoid.Health > 0 then
				targets[#targets + 1] = { player = player, hrp = root, crouched = Fighters.isCrouched(player) }
			end
		end
	end
	return targets
end

local function teleportPlayer(player, toLobby)
	local character = player.Character
	if not character then
		return
	end
	local offset = Vector3.new(rng:NextNumber(-8, 8), 0, rng:NextNumber(-4, 4))
	local base = toLobby and Config.LobbySpawn or Config.PlayerSpawn
	character:PivotTo(CFrame.new(base + offset))
end

-- ---------------------------- rewards ----------------------------
-- Daily login bonus (UTC day based, grows with a streak) and coins for time in
-- a session. Playtime milestones are per session on purpose - they reward playing
-- now, not hoarding.
local session = {}
-- free class rolls earned from playtime (consumed by the class chest)
local freeRolls = {}

local function dayNumber()
	return math.floor(os.time() / 86400)
end

local function claimDaily(player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	local today = dayNumber()
	if (data.lastDaily or 0) >= today then
		return
	end

	local rewards = Config.Rewards or {}
	local streak = 1
	if (data.lastDaily or 0) == today - 1 then
		streak = math.min((data.streak or 0) + 1, rewards.dailyStreakMax or 7)
	end
	data.lastDaily = today
	data.streak = streak

	local coins = (rewards.dailyCoins or 150) + (streak - 1) * (rewards.dailyStreakBonus or 50)
	local total = PlayerData.addCoins(player, coins)
	PlayerData.save(player)
	Toast:FireClient(player, "DAILY REWARD: +" .. coins .. " coins   (day " .. streak .. ", you have " .. total .. ")")
end

local function grantPlaytimeReward(player, step)
	local parts = {}
	if step.coins then
		PlayerData.addCoins(player, step.coins)
		parts[#parts + 1] = step.coins .. " coins"
	end

	if step.boon then
		local fighter = Fighters.get(player)
		local options = Upgrades.roll(1, rng, fighter and fighter.upgradeIds or {})
		local boon = options and options[1]
		if boon then
			Fighters.applyUpgrade(player, boon)
			parts[#parts + 1] = "boon: " .. boon.name
		end
	end

	if step.damageBoost then
		local fighter = Fighters.get(player)
		if fighter then
			fighter.pendingBoost = math.max(fighter.pendingBoost or 1, step.damageBoost)
		end
		parts[#parts + 1] = step.damageBoost .. "x damage next dungeon"
	end

	if step.classRoll then
		freeRolls[player] = (freeRolls[player] or 0) + step.classRoll
		parts[#parts + 1] = step.classRoll .. " free class roll"
	end

	PlayerData.save(player)
	local summary = #parts > 0 and table.concat(parts, ", ") or "reward"
	Toast:FireClient(player, "PLAYTIME REWARD (" .. (step.minutes or 0) .. " min): " .. summary)
end

local function trackPlaytime(player, dt)
	local entry = session[player]
	if not entry then
		entry = { seconds = 0, claimed = {} }
		session[player] = entry
	end
	entry.seconds = entry.seconds + dt

	local rewards = Config.Rewards or {}
	for index, step in ipairs(rewards.playtime or {}) do
		local need = (step.minutes or 0) * 60
		if not entry.claimed[index] and entry.seconds >= need then
			entry.claimed[index] = true
			grantPlaytimeReward(player, step)
		end
	end
end


local function nextPlaytimeSeconds(player)
	local entry = session[player]
	local seconds = entry and entry.seconds or 0
	for index, step in ipairs((Config.Rewards or {}).playtime or {}) do
		local need = (step.minutes or 0) * 60
		if not (entry and entry.claimed[index]) and seconds < need then
			return math.max(0, need - seconds)
		end
	end
	return nil
end

local function stateFor(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local fighter = Fighters.get(player)
	local boss = Enemies.boss()
	local upgradeList = Fighters.upgradeNames(player)
	return {
		phase = phase,
		room = room,
		maxRooms = Config.MaxRooms,
		time = math.max(0, math.ceil(timeLeft)),
		hp = humanoid and humanoid.Health or 0,
		maxHp = humanoid and humanoid.MaxHealth or Config.PlayerMaxHP,
		down = fighter and fighter.down or false,
		reviveIn = fighter and math.max(0, math.ceil(fighter.downUntil - os.clock())) or 0,
		sword = Fighters.swordFor(player).name,
		damage = Fighters.damageOf(player),
		cool = Fighters.cooldowns(player),
		bossHP = boss and boss.hp or 0,
		bossMax = boss and boss.maxHp or 0,
		bossName = Config.dungeon(currentDungeon).bossName or "BOSS",
		upgrades = upgradeList,
		classId = fighter and fighter.classId or "Knight",
		scrap = fighter and (fighter.scrap or 0) or 0,
		tier = Fighters.tierFor(player),
		combo = Fighters.combo(player),
		title = equippedTitle(player).name,
		difficulty = (Config.ActiveDifficulty and Config.ActiveDifficulty.id) or "normal",
		ruleName = Config.ActiveRule and Config.ActiveRule.name or "",
		ruleText = Config.ActiveRule and Config.ActiveRule.text or "",
		nextRewardIn = nextPlaytimeSeconds(player),
		dailyReady = (PlayerData.get(player) and (PlayerData.get(player).lastDaily or 0) or 0) < dayNumber(),
		chosenTitle = (PlayerData.get(player) and PlayerData.get(player).title) or "",
		skins = (PlayerData.get(player) and PlayerData.get(player).skins) or {},
		skinChoice = (PlayerData.get(player) and PlayerData.get(player).skinChoice) or {},
		titles = (function()
			local list = {}
			for _, title in ipairs(Config.Titles) do
				list[#list + 1] = {
					id = title.id,
					name = title.name,
					unlocked = titleUnlocked(player, title),
				}
			end
			return list
		end)(),
		crouched = Fighters.isCrouched(player),
		bestFloor = (PlayerData.get(player) and PlayerData.get(player).bestFloor) or 0,
		clears = (PlayerData.get(player) and PlayerData.get(player).clears) or {},
		godly = fighter and fighter.godly or false,
		doubleCoins = fighter and fighter.doubleCoins or false,
		doubleDamage = fighter and fighter.doubleDamage or false,
		ammo = fighter and fighter.ammo or 0,
		magSize = (fighter and fighter.magSize) or Config.SoldierMagSize,
		reloadLeft = fighter and fighter.reloadEnds and math.max(0, fighter.reloadEnds - os.clock()) or 0,
		dungeon = currentDungeon,
		cleared = (PlayerData.get(player) and PlayerData.get(player).cleared) or {},
		alive = Fighters.aliveCount(),
		total = #Players:GetPlayers(),
		coins = (PlayerData.get(player) and PlayerData.get(player).coins) or 0,
		owned = (PlayerData.get(player) and PlayerData.get(player).owned) or {},
	}
end

PickTitle.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "string" then
		return
	end
	local picked = nil
	for _, title in ipairs(Config.Titles) do
		if title.id == id then
			picked = title
			break
		end
	end
	if not picked or not titleUnlocked(player, picked) then
		return
	end
	PlayerData.setTitle(player, picked.id)
	refreshTitle(player, false)
	State:FireClient(player, stateFor(player))
end)

local function sendState(player)
	State:FireClient(player, stateFor(player))
end

local function broadcast()
	for _, player in ipairs(Players:GetPlayers()) do
		State:FireClient(player, stateFor(player))
	end
end

local function resetRoomState()
	queue = {}
	queueIndex = 1
	queueElapsed = 0
	upgradeOptions = {}
	upgradePicked = {}
end

local function startLobby()
	phase = "Lobby"
	Fighters.lobbyMode = true
	timeLeft = Config.LobbyTime
	room = 0
	resetRoomState()
	Enemies.clear()
	Servants.clear()
	Servants.clear()
	World.setBossMode(false)
	World.setRoom(0)
	Cards:FireAllClients({})
	Fighters.reviveEnabled = true
	Fighters.resetAll()

	-- back to the waiting hall: the arena is for fighting, not for standing in
	for _, player in ipairs(Players:GetPlayers()) do
		teleportPlayer(player, true)
	end
end

local function startRoom()
	local playerCount = #Players:GetPlayers()
	if playerCount == 0 then
		startLobby()
		return
	end

	room = room + 1
	phase = "Fight"
	Fighters.lobbyMode = false
	timeLeft = 0
	resetRoomState()
	Enemies.clear()
	Servants.clear()
	queue = buildQueue(room)
	World.setRoom(room)
	World.setBossMode(isBossRoom(room))

	for _, player in ipairs(Players:GetPlayers()) do
		local fighter = Fighters.get(player)
		if fighter then
			fighter.cooldowns = { Dash = 0, Spin = 0, Slam = 0, Rally = 0, Hunter = 0, Rain = 0, Berserk = 0, Nova = 0, Meteor = 0, Chain = 0, Rush = 0, Consecrate = 0, Aegis = 0, Grenade = 0, Reinforce = 0, Airstrike = 0, Scythe = 0, Harvest = 0, Army = 0, Judgement = 0, Ascend = 0, Realm = 0 }
			Fighters.revive(player)
			teleportPlayer(player)

			-- a playtime boost armed earlier applies to this whole dungeon
			if fighter.pendingBoost then
				fighter.stats.damageMul = fighter.stats.damageMul * fighter.pendingBoost
				Toast:FireClient(player, fighter.pendingBoost .. "x DAMAGE ARMED FOR THIS DUNGEON")
				fighter.pendingBoost = nil
			end
		end
	end

	if isBossRoom(room) then
		sfx("boss")
		sfx("boss")
		Toast:FireAllClients(Config.dungeon(currentDungeon).bossToast or "THE BOSS AWAKENS")
	elseif isAbyssRoom(room) then
		Toast:FireAllClients("ABYSS " .. floorOf(room) .. " - FIGHT!")
	else
		Toast:FireAllClients("ROOM " .. room .. " - FIGHT!")
	end
end

local function giveUpgrades()
	phase = "Upgrade"
	timeLeft = Config.UpgradeTime
	upgradeOptions = {}
	upgradePicked = {}

	for _, player in ipairs(Players:GetPlayers()) do
		local fighter = Fighters.get(player)
		Fighters.revive(player)
		local rule = Config.ActiveRule
		Fighters.heal(player, Config.HealBetweenRooms * ((rule and rule.noHeal) and 0 or 1))
		if fighter then
			local options = Upgrades.roll(3, rng, fighter.upgradeIds)
			local ids = {}
			for _, upgrade in ipairs(options) do
				ids[#ids + 1] = upgrade.id
			end
			upgradeOptions[player] = ids
			Cards:FireClient(player, ids)
		end
	end
end

local restartQueued = false

local function restartRoom()
	if phase ~= "Fight" then
		return
	end

	Enemies.clear()
	Servants.clear()
	Shots.clear()
	queue = buildQueue(room)
	queueIndex = 1
	queueElapsed = 0
	World.setRoom(room)

	for _, player in ipairs(Players:GetPlayers()) do
		local fighter = Fighters.get(player)
		if fighter then
			fighter.cooldowns = {
				Dash = 0, Spin = 0, Slam = 0, Rally = 0,
				Hunter = 0, Rain = 0, Berserk = 0,
				Nova = 0, Meteor = 0, Chain = 0,
				Rush = 0, Consecrate = 0, Aegis = 0,
				Grenade = 0, Reinforce = 0, Airstrike = 0,
				Scythe = 0, Harvest = 0, Army = 0,
				Judgement = 0, Ascend = 0, Realm = 0,
			}
			fighter.hitCombo = 0
			fighter.hitComboExpire = 0
			Fighters.revive(player)
			teleportPlayer(player)
		end
	end

	Toast:FireAllClients("ROOM " .. room .. " RESTARTED")
end

Fighters.onDeath = function(player)
	if phase ~= "Fight" or restartQueued then
		return
	end

	-- In the abyss a death ends the run: that is what makes the floor a score.
	if isAbyssRoom(room) then
		local floor = floorOf(room)
		phase = "Defeat"
		timeLeft = Config.EndTime
		Enemies.clear()
		sfx("defeat", nil, player)
		for _, other in ipairs(Players:GetPlayers()) do
			recordAbyssRun(other, floor)
			refreshTitle(other, true)
			local best = PlayerData.get(other) and PlayerData.get(other).bestFloor or floor
			Toast:FireClient(other, "RUN OVER - ABYSS " .. floor .. "   (best " .. best .. ")")
		end
		Toast:FireAllClients("THE ABYSS TAKES YOU AT FLOOR " .. floor)
		PlayerData.saveAll()
		task.delay(1.5, refreshBoard)
		return
	end

	restartQueued = true
	sfx("defeat", nil, player)
	Toast:FireAllClients("YOU FELL - RESTARTING ROOM " .. room)
	task.delay(2.5, function()
		restartQueued = false
		if phase == "Fight" then
			restartRoom()
		end
	end)
end

local function payAbyssFloor()
	for _, player in ipairs(Players:GetPlayers()) do
		local reward = Config.Endless.coinsPerFloor or 25
		local fighter = Fighters.get(player)
		if fighter and fighter.doubleCoins then
			reward = reward * 2
		end
		PlayerData.addCoins(player, reward)
	end
	PlayerData.saveAll()
end

local function roomCleared()
	if room >= Config.MaxRooms and isBossRoom(room) then
		if room == Config.MaxRooms then
			phase = "Victory"
			timeLeft = Config.EndTime
			World.setBossMode(false)
			Enemies.clear()
			sfx("victory")
			sfx("victory")
			Toast:FireAllClients(Config.dungeon(currentDungeon).victoryToast or "VICTORY!")
			for _, player in ipairs(Players:GetPlayers()) do
				if PlayerData.markCleared(player, currentDungeon) then
					PlayerData.save(player)
					for _, other in ipairs(Config.Dungeons) do
						if other.requires == currentDungeon then
							Toast:FireClient(player, "NEW DUNGEON UNLOCKED: " .. other.name)
						end
					end
				end
				-- every completed run counts, not just the first one
				local totalClears = PlayerData.addClear(player, currentDungeon)
				refreshTitle(player, true)
				local reward = 120
				local fighter = Fighters.get(player)
				if fighter and fighter.doubleCoins then
					reward = reward * 2
				end
				local total = PlayerData.addCoins(player, reward)
				Toast:FireClient(player, "VICTORY!  +" .. reward .. " coins   (" ..
					string.upper(Config.dungeon(currentDungeon).name) .. " cleared " .. totalClears .. "x)")
			end
			PlayerData.saveAll()
			if Config.Endless.enabled then
				Toast:FireAllClients("THE ABYSS OPENS BELOW - KEEP GOING TO SET A FLOOR")
			end
		else
			-- a boss deep in the abyss
			payAbyssFloor()
			Toast:FireAllClients("BOSS SLAIN - ABYSS " .. floorOf(room) .. " CLEARED")
			giveUpgrades()
		end
	elseif isAbyssRoom(room) then
		payAbyssFloor()
		Toast:FireAllClients("ABYSS " .. floorOf(room) .. " CLEARED")
		giveUpgrades()
	else
		Toast:FireAllClients("ROOM CLEARED")
		giveUpgrades()
	end
end

local function finishUpgrades()
	for _, player in ipairs(Players:GetPlayers()) do
		local ids = upgradeOptions[player]
		if ids and not upgradePicked[player] and #ids > 0 then
			local upgrade = Upgrades.byId(ids[1])
			if upgrade then
				Fighters.applyUpgrade(player, upgrade)
			end
			upgradePicked[player] = true
		end
	end
	Cards:FireAllClients({})
	startRoom()
end

-- Every landed hit makes a noise: sword on bone, axe on plate.
local lastHitSound = 0
Enemies.onHit = function(enemy, killer, amount, crit)
	if not killer or not enemy.part then
		return
	end
	local pos = enemy.part.Position
	Hit:FireAllClients(pos, math.floor((amount or 0) + 0.5), crit == true)

	local now = os.clock()
	if now - lastHitSound < 0.045 then
		return
	end
	lastHitSound = now
	sfx("hit", pos)
end

Enemies.onKill = function(enemy, killer)
	sfx("enemyDie", enemy.deathPosition)
	if killer then
		local fighter = Fighters.get(killer)
		if fighter then
			if fighter.stats.lifesteal > 0 then
				Fighters.heal(killer, fighter.stats.lifesteal)
			end
			Fighters.addScrap(killer, enemy.reward or 0)

			-- necromancer passive: every 5 kills raises a servant
			if fighter.classId == "Necromancer" then
				fighter.killCount = (fighter.killCount or 0) + 1
				if fighter.killCount >= 5 then
					fighter.killCount = 0
					if Servants.countFor(killer) < 3 then
						local character = killer.Character
						local root = character and character:FindFirstChild("HumanoidRootPart")
						if root then
							local damage = Fighters.swordFor(killer).damage * 0.6
							Servants.spawn(killer, root.Position + Vector3.new(2.5, 0, 2.5), damage, 15, "bone")
							Toast:FireClient(killer, "A servant rises (kills renew it)")
						end
					end
				end
			end
		end
	end
end

-- Forward declaration: enemies apply elements on hit, the element code lives below.
local applyElement

Enemies.onHitPlayer = function(player, amount, source)
	sfx("hurt", nil, player)
	Fighters.damage(player, amount * (Config.EnemyDamageMultiplier or 1), source)
	-- elemental enemies leave something behind
	if source and source.element then
		applyElement(player, source.element)
	end
end

Enemies.onBossSummon = function()
	Toast:FireAllClients(Config.dungeon(currentDungeon).bossGuardToast or "THE BOSS SUMMONS ITS GUARD")
end

-- The Ice Warden goes on alert the first time it hears anything.
Enemies.onWardenAlert = function()
	Toast:FireAllClients(Config.dungeon(currentDungeon).bossGuardToast or "IT HEARD YOU")
end

-- Gives the Angelic class to whoever owns the Godly Bundle. Also used by the old
-- standalone class pass, so both routes end here.
local function grantAngelic(player)
	if PlayerData.owns(player, "Angelic") then
		return false
	end
	PlayerData.grant(player, "Angelic")
	PlayerData.save(player)
	Toast:FireClient(player, "ANGELIC CLASS UNLOCKED")
	State:FireClient(player, stateFor(player))
	return true
end

local function joinPlayer(player)	PlayerData.load(player)
	local fighter = Fighters.setup(player)

	task.spawn(function()
		local owns = false
		if (Config.GamePassClassID or 0) > 0 then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Config.GamePassClassID)
			end)
			owns = ok and result
		elseif Config.GamePassClassFreeForTesting then
			owns = true
		end

		if owns and not PlayerData.owns(player, "Angelic") then
			PlayerData.grant(player, "Angelic")
			PlayerData.save(player)
			State:FireClient(player, stateFor(player))
		end

		-- Godly Bundle owners get the Angelic class too. Granted silently on join
		-- so returning owners do not get a toast every time they connect.
		if (Config.GodlyGamePassID or 0) > 0 then
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, Config.GodlyGamePassID)
			end)
			if ok and result then
				Fighters.grantGodly(player)
				grantAngelic(player)
			end
		end
	end)

	local data = PlayerData.get(player)
	if data and data.class then
		local def = Classes.get(data.class)
		if def then
			Fighters.setClass(player, def)
		end
	end
	local fighter = Fighters.get(player)
	if fighter and data then
		fighter.skinChoices = data.skinChoice or {}
	end
	claimDaily(player)
	Leaderboard:FireClient(player, boardTop)
	State:FireClient(player, stateFor(player))

	-- the title tag has to be rebuilt on every respawn, since the head is new
	player.CharacterAdded:Connect(function()
		task.wait(0.6)
		refreshTitle(player, false)
		if phase == "Lobby" then
			teleportPlayer(player, true)
		end
	end)
	refreshTitle(player, false)
end

Players.PlayerAdded:Connect(joinPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	joinPlayer(player)
end

Players.PlayerRemoving:Connect(function(player)
	PlayerData.release(player)
	Fighters.remove(player)
	shownTitle[player] = nil
	keyHolders[player] = nil
	actionLog[player] = nil
	upgradeOptions[player] = nil
	task.delay(2, refreshBoard)
	upgradePicked[player] = nil
end)

Action.OnServerEvent:Connect(function(player, action, dir, charge)
	if typeof(action) ~= "string" then
		return
	end
	if dir ~= nil and typeof(dir) ~= "Vector3" then
		dir = nil
	end
	if typeof(charge) ~= "number" then
		charge = 0
	end

	local now = os.clock()
	local log = actionLog[player]
	if not log or now - log.start > 1 then
		log = { start = now, count = 0 }
		actionLog[player] = log
	end
	log.count = log.count + 1
	if log.count > 30 then
		return
	end

	if phase == "Upgrade" or player.Character == nil then
		return
	end
	local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end

	local fighter = Fighters.get(player)
	if not fighter then
		return
	end
	local isArcher = fighter.classId == "Archer"
	local isMage = fighter.classId == "Mage"
	local classDef = Classes.get(fighter.classId)
	local allowed = {}
	if classDef and classDef.abilities then
		for _, id in pairs(classDef.abilities) do
			allowed[id] = true
		end
	end

	if (fighter.noAttackUntil or 0) > now then
		if action == "swing" or action == "shoot" then
			return
		end
	end

	if action == "crouch" then
		Fighters.setCrouch(player, charge >= 0.5)
		return
	end

	if action == "swing" then
		sfx("swing", playerPos(player))
		if fighter.classId == "Soldier" then
			Fighters.rifle(player, dir)
		elseif not isArcher and not isMage then
			Fighters.swing(player, dir)
		end
	elseif action == "shoot" then
		sfx("swing", playerPos(player))
		if isArcher then
			Fighters.shoot(player, dir, math.clamp(charge, 0, 1))
		elseif isMage then
			Fighters.cast(player, dir, math.clamp(charge, 0, 1))
		end
	elseif action == "reload" then
		if fighter.classId == "Soldier" then
			Fighters.reload(player)
		end
	elseif action == "dash" then
		Fighters.dash(player, dir)
	elseif action == "doublejump" then
		Fighters.doubleJump(player)
	elseif allowed[action] then
		if action == "spin" then
			Fighters.spin(player)
		elseif action == "slam" then
			Fighters.slam(player)
		elseif action == "rally" then
			Fighters.rally(player)
		elseif action == "hunter" then
			Fighters.hunterShot(player, dir)
		elseif action == "rain" then
			Fighters.arrowRain(player)
		elseif action == "berserk" then
			Fighters.berserk(player)
		elseif action == "nova" then
			Fighters.frostNova(player)
		elseif action == "meteor" then
			Fighters.meteor(player, dir)
		elseif action == "chain" then
			Fighters.chainLightning(player)
		elseif action == "rush" then
			Fighters.rapidStrikes(player)
		elseif action == "consecrate" then
			Fighters.consecrate(player)
		elseif action == "aegis" then
			Fighters.aegis(player)
		elseif action == "grenade" then
			Fighters.grenade(player, dir)
		elseif action == "reinforce" then
			Fighters.reinforce(player)
		elseif action == "airstrike" then
			Fighters.airstrike(player, dir)
		elseif action == "scythe" then
			Fighters.scytheDash(player, dir)
		elseif action == "harvest" then
			Fighters.harvest(player)
		elseif action == "army" then
			Fighters.army(player)
		elseif action == "judgement" then
			Fighters.divineJudgement(player)
		elseif action == "ascend" then
			Fighters.ascension(player, dir)
		elseif action == "realm" then
			Fighters.divineRealm(player)
		end
	end
end)

Pick.OnServerEvent:Connect(function(player, id)
	if phase ~= "Upgrade" or typeof(id) ~= "string" then
		return
	end
	local ids = upgradeOptions[player]
	if not ids or upgradePicked[player] then
		return
	end
	for _, optionId in ipairs(ids) do
		if optionId == id then
			local upgrade = Upgrades.byId(id)
			if upgrade then
				Fighters.applyUpgrade(player, upgrade)
				Toast:FireClient(player, "Boons gained: " .. upgrade.name)
			end
			upgradePicked[player] = true
			return
		end
	end
end)

-- ---------------------------- class chest ----------------------------
local function shopPayload(player)
	local data = PlayerData.get(player) or { coins = 0, owned = {}, class = "Knight" }
	return {
		coins = data.coins or 0,
		owned = data.owned or {},
		equipped = data.class or "Knight",
		cost = Classes.rollCost,
		refund = Classes.duplicateRefund,
		freeRolls = freeRolls[player] or 0,
	}
end

-- There is no chest in the world any more: the HUD's CLASSES button asks the
-- server to open the panel, and the server decides whether it is allowed.
ShopOpen.OnServerEvent:Connect(function(player)
	if phase == "Fight" then
		Toast:FireClient(player, "The class chest is sealed during a fight")
		return
	end
	ShopState:FireClient(player, shopPayload(player))
end)

ShopRoll.OnServerEvent:Connect(function(player)
	local data = PlayerData.get(player)
	if not data then
		return
	end
	if phase == "Fight" then
		Toast:FireClient(player, "The chest is sealed during a fight")
		return
	end

	-- a free roll from playtime rewards is spent before coins
	if (freeRolls[player] or 0) > 0 then
		freeRolls[player] = freeRolls[player] - 1
	elseif (data.coins or 0) < Classes.rollCost then
		ShopResult:FireClient(player, { ok = false, reason = "Not enough coins" })
		return
	else
		data.coins = data.coins - Classes.rollCost
	end
	local picked = Classes.roll(rng)
	local isNew = not PlayerData.owns(player, picked.id)
	local refund = 0
	if isNew then
		PlayerData.grant(player, picked.id)
	else
		refund = Classes.duplicateRefund
		data.coins = data.coins + refund
	end
	PlayerData.save(player)

	ShopResult:FireClient(player, {
		ok = true,
		classId = picked.id,
		isNew = isNew,
		refund = refund,
		payload = shopPayload(player),
	})
end)

ShopEquip.OnServerEvent:Connect(function(player, classId)
	if typeof(classId) ~= "string" then
		return
	end
	local data = PlayerData.get(player)
	if not data then
		return
	end
	if classId ~= "Knight" and not PlayerData.owns(player, classId) then
		return
	end
	local def = Classes.get(classId)
	if not def then
		return
	end
	data.class = classId
	PlayerData.save(player)
	Fighters.setClass(player, def)
	ShopState:FireClient(player, shopPayload(player))
	Toast:FireClient(player, "Class equipped: " .. def.name)
end)

BuySword.OnServerEvent:Connect(function(player, tier)
	if typeof(tier) ~= "number" then
		return
	end
	tier = math.floor(tier)

	local fighter = Fighters.get(player)
	if not fighter then
		return
	end
	local price = Config.SwordPrices[tier]
	if not price then
		return
	end
	if fighter.godly then
		Toast:FireClient(player, "Your Godly Sword is already the best there is")
		return
	end
	if fighter.tier >= tier then
		return
	end
	if (fighter.scrap or 0) < price then
		Toast:FireClient(player, "You need " .. price .. " monster coins")
		return
	end

	fighter.scrap = fighter.scrap - price
	Fighters.setTier(player, tier)
	sfx("purchase", nil, player)
	Toast:FireClient(player, Config.swordForTier(tier).name .. " bought!")
end)

-- ---------------------------------------------------------------- game passes
-- Three passes share one purchase path: the Godly Bundle, 2x Money, 2x Damage.
local function passIdOf(key)
	if key == "godly" then
		return Config.GodlyGamePassID or 0
	elseif key == "coins" then
		return Config.CoinPassID or 0
	elseif key == "damage" then
		return Config.DamagePassID or 0
	end
	return 0
end

local function passNameOf(key)
	if key == "godly" then
		return Config.GodlyPassName or "Godly Bundle"
	elseif key == "coins" then
		return Config.CoinPassName or "2x Money"
	elseif key == "damage" then
		return Config.DamagePassName or "2x Damage"
	end
	return "Pass"
end

local function grantPass(player, key)
	local granted = false
	if key == "godly" then
		granted = Fighters.grantGodly(player)
		-- One purchase, both rewards: the bundle now includes the Angelic class.
		grantAngelic(player)
	elseif key == "coins" then
		granted = Fighters.grantCoinPass(player)
	elseif key == "damage" then
		granted = Fighters.grantDamagePass(player)
	end
	if granted then
		Toast:FireClient(player, passNameOf(key) .. " UNLOCKED")
		broadcast()
	else
		Toast:FireClient(player, "You already own " .. passNameOf(key))
	end
end

local function requestPass(player, key)
	local id = passIdOf(key)
	if id <= 0 then
		Toast:FireClient(player, passNameOf(key) .. " is not on sale yet (pass id not set)")
		return
	end

	local ok, owns = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	if ok and owns then
		grantPass(player, key)
		return
	end

	local prompted = pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, id)
	end)
	if not prompted then
		Toast:FireClient(player, "Could not open the Robux shop - try again")
	end
end

BuyPass.OnServerEvent:Connect(function(player, key)
	if typeof(key) ~= "string" then
		key = "godly"
	end
	requestPass(player, key)
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	local key = nil
	if passId == (Config.GodlyGamePassID or 0) and (Config.GodlyGamePassID or 0) > 0 then
		key = "godly"
	elseif passId == (Config.CoinPassID or 0) and (Config.CoinPassID or 0) > 0 then
		key = "coins"
	elseif passId == (Config.DamagePassID or 0) and (Config.DamagePassID or 0) > 0 then
		key = "damage"
	end
	if not key then
		return
	end
	grantPass(player, key)
	PlayerData.save(player)
end)


-- ------------------------------------------------------------ secret code
-- Type the code in game (press ; in the HUD) to unlock every class on the account.
-- Validated here, not on the client, so it cannot be faked by editing the HUD.
SecretCode.OnServerEvent:Connect(function(player, text)
	if typeof(text) ~= "string" then
		return
	end
	local code = Config.SecretCode or ""
	if code == "" or string.upper(text) ~= string.upper(code) then
		return
	end
	if not PlayerData.get(player) then
		return
	end

	local granted = 0
	for _, def in ipairs(Classes.list) do
		if not PlayerData.owns(player, def.id) then
			PlayerData.grant(player, def.id)
			granted = granted + 1
		end
	end
	PlayerData.save(player)
	ShopState:FireClient(player, shopPayload(player))
	sfx("victory", nil, player)
	if granted > 0 then
		Toast:FireClient(player, "SECRET CODE ACCEPTED - " .. granted .. " CLASSES UNLOCKED")
	else
		Toast:FireClient(player, "SECRET CODE ACCEPTED - you already own every class")
	end
end)

-- Skins: buy or wear one. Cheapest coin sink in the game, and it is purely visual.
-- Validated here so the client cannot grant itself a skin it did not pay for.
BuySkin.OnServerEvent:Connect(function(player, key)
	if typeof(key) ~= "string" then
		return
	end
	local tierId, skinId = string.match(key, "^(%w+):(%w+)$")
	if not tierId or not skinId then
		return
	end
	local skin = Config.skinFor(tierId, skinId)
	if not skin then
		return
	end

	local data = PlayerData.get(player)
	local fighter = Fighters.get(player)
	if not data or not fighter then
		return
	end

	local owned = false
	for _, entry in ipairs(data.skins or {}) do
		if entry == key then
			owned = true
			break
		end
	end

	if not owned then
		if (data.coins or 0) < skin.price then
			Toast:FireClient(player, "You need " .. skin.price .. " coins for " .. skin.name)
			return
		end
		data.coins = data.coins - skin.price
		data.skins = data.skins or {}
		data.skins[#data.skins + 1] = key
		Toast:FireClient(player, "BOUGHT " .. skin.name .. "  (-" .. skin.price .. " coins)")
	end

	data.skinChoice = data.skinChoice or {}
	data.skinChoice[tierId] = skinId
	fighter.skinChoices = data.skinChoice
	PlayerData.save(player)
	Fighters.refresh(player)
	State:FireClient(player, stateFor(player))
end)

-- Rolling for a skin: same deal as the class chest. The server picks, so the
-- client cannot choose its result.
SkinRoll.OnServerEvent:Connect(function(player)
	local data = PlayerData.get(player)
	local fighter = Fighters.get(player)
	if not data or not fighter then
		return
	end
	if phase == "Fight" then
		Toast:FireClient(player, "Not during a fight")
		return
	end

	local roll = Config.SkinRoll or {}
	local cost = roll.cost or 50
	if (data.coins or 0) < cost then
		SkinResult:FireClient(player, { ok = false, reason = "Not enough coins" })
		return
	end
	data.coins = data.coins - cost

	-- every skin in the game is in the pool
	local pool = {}
	for _, tierDef in ipairs(Config.Swords) do
		for _, skin in ipairs(Config.skinsFor(tierDef.id)) do
			pool[#pool + 1] = { tier = tierDef, skin = skin, key = tierDef.id .. ":" .. skin.id }
		end
	end
	if #pool == 0 then
		return
	end
	local picked = pool[rng:NextInteger(1, #pool)]

	data.skins = data.skins or {}
	local isNew = true
	for _, entry in ipairs(data.skins) do
		if entry == picked.key then
			isNew = false
			break
		end
	end

	local refund = 0
	if isNew then
		data.skins[#data.skins + 1] = picked.key
	else
		refund = roll.refund or 20
		data.coins = data.coins + refund
	end

	if isNew then
		data.skinChoice = data.skinChoice or {}
		data.skinChoice[picked.tier.id] = picked.skin.id
		fighter.skinChoices = data.skinChoice
		Fighters.refresh(player)
	end

	PlayerData.save(player)
	SkinResult:FireClient(player, {
		ok = true,
		key = picked.key,
		tierId = picked.tier.id,
		tierName = picked.tier.name,
		skinName = picked.skin.name,
		isNew = isNew,
		refund = refund,
		coins = data.coins or 0,
	})
	State:FireClient(player, stateFor(player))
end)

SelectDifficulty.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" then
		return
	end
	if phase ~= "Lobby" then
		Toast:FireClient(player, "Finish the run before changing difficulty")
		return
	end
	local mode = Config.difficultyFor(id)
	Config.ActiveDifficulty = mode
	Toast:FireAllClients("DIFFICULTY: " .. mode.name)
	broadcast()
end)

SelectDungeon.OnServerEvent:Connect(function(player, id)
	if typeof(id) ~= "string" then
		return
	end
	for _, dungeon in ipairs(Config.Dungeons) do
		if dungeon.id == id then
			if dungeon.requires and not PlayerData.hasCleared(player, dungeon.requires) then
				local requiredName = dungeon.requires
				for _, other in ipairs(Config.Dungeons) do
					if other.id == dungeon.requires then
						requiredName = other.name
					end
				end
				Toast:FireClient(player, "Clear " .. requiredName .. " first")
				return
			end
			if phase ~= "Lobby" then
				Toast:FireClient(player, "Finish the run before changing dungeon")
				return
			end
			currentDungeon = id
			arena = World.build(currentDungeon)
			Config.ActiveRule = dungeon.rule
			for _, other in ipairs(Players:GetPlayers()) do
				teleportPlayer(other, phase == "Lobby")
			end
			Toast:FireAllClients("Dungeon set to " .. dungeon.name)
			broadcast()
			return
		end
	end
end)

-- ---------------------------- dungeon rules ----------------------------
-- Two rules need more than a stat: a periodic floor slam, and the Rift moving
-- players around. Both only run during a fight.
local hazardTimer = 0
local warpTimer = 0

local function runRuleHazard(dt)
	local rule = Config.ActiveRule
	if not rule or not rule.hazard then
		return
	end
	hazardTimer = hazardTimer - dt
	if hazardTimer > 0 then
		return
	end
	hazardTimer = rule.hazard.every or 6

	local players = Players:GetPlayers()
	if #players == 0 then
		return
	end
	local chosen = players[rng:NextInteger(1, #players)]
	local character = chosen.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end

	local radius = rule.hazard.radius or 12
	local spot = Vector3.new(hrp.Position.X, 0.4, hrp.Position.Z)
	local ring = Instance.new("Part")
	ring.Name = "RuleWarning"
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 120, 60)
	ring.Transparency = 0.35
	ring.Size = Vector3.new(radius * 2, 0.25, radius * 2)
	ring.CFrame = CFrame.new(spot)
	ring.Parent = workspace

	task.delay(rule.hazard.warning or 1.3, function()
		if ring.Parent then
			ring:Destroy()
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local dx = root.Position.X - spot.X
				local dz = root.Position.Z - spot.Z
				if math.sqrt(dx * dx + dz * dz) <= radius then
					Fighters.damage(player, rule.hazard.damage or 60, nil)
				end
			end
		end
	end)
end

local function runRuleWarp(dt)
	local rule = Config.ActiveRule
	if not rule or not rule.warp then
		return
	end
	warpTimer = warpTimer - dt
	if warpTimer > 0 then
		return
	end
	warpTimer = rule.warp.every or 18

	local reach = 62 * (World.scale() or 1)
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character and character.PrimaryPart then
			character:PivotTo(CFrame.new(Vector3.new(rng:NextNumber(-reach, reach), 6, rng:NextNumber(-reach, reach))))
		end
	end
	Toast:FireAllClients("THE RIFT MOVES YOU")
end

-- ---------------------------- elements ----------------------------
-- Burn ticks, chill slows. Applied by enemies that carry an element, and shown
-- with a toast so the player knows why their health is dropping.
local burnUntil = {}
local chillUntil = {}

applyElement = function(player, element)
	local combat = Config.Combat or {}
	if element == "fire" then
		burnUntil[player] = os.clock() + ((combat.burn and combat.burn.seconds) or 3)
		Toast:FireClient(player, "BURNING")
	elseif element == "ice" then
		chillUntil[player] = os.clock() + ((combat.chill and combat.chill.seconds) or 3)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			local base = humanoid.WalkSpeed
			humanoid.WalkSpeed = base * ((combat.chill and combat.chill.slow) or 0.65)
			task.delay((combat.chill and combat.chill.seconds) or 3, function()
				if humanoid.Parent then
					humanoid.WalkSpeed = base
				end
			end)
		end
		Toast:FireClient(player, "CHILLED")
	end
end

local burnTick = 0
local function updateElements(dt)
	burnTick = burnTick + dt
	if burnTick < 1 then
		return
	end
	burnTick = 0
	local combat = Config.Combat or {}
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local untilTime = burnUntil[player]
		if untilTime and untilTime > now then
			local fighter = Fighters.get(player)
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if fighter and humanoid and humanoid.Health > 0 then
				Fighters.damage(player, humanoid.MaxHealth * ((combat.burn and combat.burn.dps) or 0.012), nil)
			end
		elseif untilTime then
			burnUntil[player] = nil
		end
	end
end

local stateClock = 0
RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.2)

	World.update(dt)
	Swords.update(dt)
	Fighters.update(dt)
	Enemies.targets = gatherTargets()

	if phase == "Lobby" then
		if #Players:GetPlayers() > 0 then
			timeLeft = timeLeft - dt
		end
		if timeLeft <= 0 then
			startRoom()
		end
	elseif phase == "Fight" then
		queueElapsed = queueElapsed + dt
		while queueIndex <= #queue and queueElapsed >= queue[queueIndex].delay do
			local entry = queue[queueIndex]
			local basePoint = Config.EnemySpawnPoints[rng:NextInteger(1, #Config.EnemySpawnPoints)]
			local scale = World.scale() or 1
			local spawnPoint = Vector3.new(basePoint.X * scale, basePoint.Y, basePoint.Z * scale)
			Enemies.spawn(entry.kind, spawnPoint, room)
			queueIndex = queueIndex + 1
		end

		Enemies.update(dt)
		Shots.update(dt)
		Servants.update(dt)
		runRuleHazard(dt)
		runRuleWarp(dt)
		updateElements(dt)

		if #Players:GetPlayers() > 0 and queueIndex > #queue and Enemies.count() == 0 then
			roomCleared()
		end
	elseif phase == "Upgrade" then
		timeLeft = timeLeft - dt
		local allPicked = true
		for _, player in ipairs(Players:GetPlayers()) do
			if not upgradePicked[player] then
				allPicked = false
				break
			end
		end
		if allPicked and #Players:GetPlayers() > 0 then
			timeLeft = math.min(timeLeft, 0.6)
		end
		if timeLeft <= 0 then
			finishUpgrades()
		end
	elseif phase == "Victory" or phase == "Defeat" then
		Enemies.update(dt)
		timeLeft = timeLeft - dt
		if timeLeft <= 0 then
			-- Victory leads straight into the abyss; only a defeat ends the run.
			if phase == "Victory" and Config.Endless.enabled then
				startRoom()
			else
				startLobby()
			end
		end
	end

	-- playtime rewards accrue in every phase, not just fights
	for _, player in ipairs(Players:GetPlayers()) do
		trackPlaytime(player, dt)
	end

	stateClock = stateClock + dt
	if stateClock >= 0.12 then
		stateClock = 0
		broadcast()
	end
end)

startLobby()

-- the board is read from the DataStore a few times a minute, and once at boot
task.spawn(function()
	refreshBoard()
	while true do
		task.wait(60)
		refreshBoard()
	end
end)

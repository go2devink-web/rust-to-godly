-- Per-player saved data: coins, unlocked items, chosen class.
-- Uses DataStore when it is available (published games, Studio with API services on)
-- and quietly falls back to a session-only wallet when it is not.
local DataStoreService = game:GetService("DataStoreService")

local PlayerData = {}

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("RustToGodlyWallet_v1")
end)

local cache = {}

local function blank()
	return {
		coins = 150, -- welcome purse, enough for two rolls
		owned = {},
		cleared = {},
		clears = {}, -- { keep = 12, crypt = 3 } - how many times each was beaten
		class = "Knight",
		bestFloor = 0, -- deepest Abyss floor ever reached
		title = "", -- the title they picked; "" means "wear the best one"
		lastDaily = 0, -- UTC day number of the last daily reward
		streak = 0, -- consecutive days claimed
		skins = {}, -- owned skins, "tierId:skinId"
		skinChoice = {}, -- tierId -> skinId
	}
end

function PlayerData.load(player)
	if cache[player] then
		return cache[player]
	end

	local data = nil
	if store then
		local success, result = pcall(function()
			return store:GetAsync("player_" .. tostring(player.UserId))
		end)
		if success and type(result) == "table" then
			data = result
		end
	end

	if not data then
		data = blank()
	end
	if type(data.coins) ~= "number" then
		data.coins = 0
	end
	if type(data.owned) ~= "table" then
		data.owned = {}
	end
	if type(data.cleared) ~= "table" then
		data.cleared = {}
	end
	if type(data.class) ~= "string" then
		data.class = "Knight"
	end
	if type(data.bestFloor) ~= "number" then
		data.bestFloor = 0
	end
	if type(data.title) ~= "string" then
		data.title = ""
	end
	if type(data.lastDaily) ~= "number" then
		data.lastDaily = 0
	end
	if type(data.streak) ~= "number" then
		data.streak = 0
	end
	if type(data.skins) ~= "table" then
		data.skins = {}
	end
	if type(data.skinChoice) ~= "table" then
		data.skinChoice = {}
	end
	if type(data.clears) ~= "table" then
		data.clears = {}
	end

	cache[player] = data
	return data
end

function PlayerData.get(player)
	return cache[player]
end

function PlayerData.addCoins(player, amount)
	local data = cache[player] or PlayerData.load(player)
	data.coins = math.max(0, math.floor((data.coins or 0) + amount))
	return data.coins
end

function PlayerData.hasCleared(player, dungeonId)
	local data = cache[player]
	if not data or type(data.cleared) ~= "table" then
		return false
	end
	for _, id in ipairs(data.cleared) do
		if id == dungeonId then
			return true
		end
	end
	return false
end

function PlayerData.markCleared(player, dungeonId)
	local data = cache[player] or PlayerData.load(player)
	if PlayerData.hasCleared(player, dungeonId) then
		return false
	end
	data.cleared[#data.cleared + 1] = dungeonId
	return true
end

function PlayerData.owns(player, itemId)	local data = cache[player]
	if not data then
		return false
	end
	for _, id in ipairs(data.owned) do
		if id == itemId then
			return true
		end
	end
	return false
end

function PlayerData.grant(player, itemId)
	local data = cache[player] or PlayerData.load(player)
	if not PlayerData.owns(player, itemId) then
		data.owned[#data.owned + 1] = itemId
	end
	return data.owned
end

function PlayerData.clearCount(player, dungeonId)
	local data = cache[player]
	if not data or type(data.clears) ~= "table" then
		return 0
	end
	return data.clears[dungeonId] or 0
end

-- Counts one beaten dungeon. Returns the new total, so callers can toast a milestone.
function PlayerData.addClear(player, dungeonId)
	local data = cache[player] or PlayerData.load(player)
	data.clears = data.clears or {}
	data.clears[dungeonId] = (data.clears[dungeonId] or 0) + 1
	return data.clears[dungeonId]
end

function PlayerData.setTitle(player, id)
	local data = cache[player] or PlayerData.load(player)
	data.title = id or ""
	PlayerData.save(player)
	return data.title
end

function PlayerData.recordFloor(player, floor)
	local data = cache[player] or PlayerData.load(player)
	if floor > (data.bestFloor or 0) then
		data.bestFloor = floor
		PlayerData.save(player)
		return true
	end
	return false
end

function PlayerData.save(player)
	local data = cache[player]
	if not data or not store then
		return
	end
	pcall(function()
		store:SetAsync("player_" .. tostring(player.UserId), data)
	end)
end

function PlayerData.release(player)
	PlayerData.save(player)
	cache[player] = nil
end

function PlayerData.saveAll()
	for player in pairs(cache) do
		PlayerData.save(player)
	end
end

return PlayerData

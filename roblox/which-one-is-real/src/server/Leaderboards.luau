-- Classements mondiaux du lobby : meilleurs détectives et meilleurs menteurs.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Leaderboards = {}

local BOARDS = { detective = "BestDetectives_v1", liar = "BestLiars_v1" }
local REFRESH = 120

local stores = {}
local names = {}

for stat, storeName in BOARDS do
	pcall(function() -- échoue si le jeu n'est pas publié
		stores[stat] = DataStoreService:GetOrderedDataStore(storeName)
	end)
end

function Leaderboards.submit(player, data)
	for stat, store in stores do
		if data[stat] > 0 then
			pcall(store.SetAsync, store, tostring(player.UserId), data[stat])
		end
	end
end

local function nameOf(userId)
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if not ok then
			return "?"
		end
		names[userId] = name
	end
	return names[userId]
end

function Leaderboards.start(labels)
	task.spawn(function()
		while true do
			for stat, store in stores do
				local ok, pages = pcall(store.GetSortedAsync, store, false, 10)
				if ok then
					local lines = {}
					for rank, entry in pages:GetCurrentPage() do
						local userId = tonumber(entry.key)
						if userId then
							table.insert(lines, rank .. ". " .. nameOf(userId) .. " — " .. entry.value)
						end
					end
					labels[stat].Text = if #lines > 0 then table.concat(lines, "\n") else "—"
				end
			end
			task.wait(REFRESH)
		end
	end)
end

return Leaderboards

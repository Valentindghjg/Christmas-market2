--!strict
-- Playtest steps 62-63 (full mode): leaderboards (CM2-G12b, docs/archive/plans/CM2-G12b.md).
-- Installed by RunPlaytest.execute after Steps/DayNight. Step 62 forces a collect and flush
-- into the `_Studio` ordered stores, checks the stored values against the save, the ledger and
-- the playtime, the rate limit, and the published rows and "You" attributes after a refresh;
-- step 63 checks the four boards on the square and the published attributes.
return function(ctx: any)
	local R = ctx.R
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local S = ctx.S
	local snap = ctx.snap

	local DataStoreService = game:GetService("DataStoreService")
	local HttpService = ctx.HttpService
	local ReplicatedStorage = ctx.ReplicatedStorage
	local LeaderboardView = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LeaderboardView") :: any)
	local Config = ctx.GameConfig.Leaderboards

	local function studioStore(key: string): OrderedDataStore
		return DataStoreService:GetOrderedDataStore(string.format(Config.StoreFormat, key) .. Config.StudioSuffix)
	end

	local function stored(board: string, key: string): any
		return studioStore(board):GetAsync(key)
	end

	addStep("62", "LEADERBOARD_FLUSH", { "03" }, function()
		local userText = tostring(R.userId)
		local playerKey = "player_" .. userText

		-- (a) playtime accrues while the save is ready.
		local pendingOk = poll(function()
			local pending = call("leaderboardStats", nil).playtimePending[userText]
			return type(pending) == "number" and pending >= 1
		end, 15)
		check(pendingOk, "no pending playtime within 15 s")

		-- (b) the stored hours before the flush.
		local before = stored("HoursPlayed", playerKey) or 0

		-- (c) a forced collect writes.
		local forced = call("leaderboardCollect", { force = true })
		check(forced.skipped == nil, "forced collect skipped: " .. tostring(forced.skipped))

		-- (d) the stored values match the save, the ledger and the playtime.
		local state = snap(R.userId)
		local saveId = realPlayer():GetAttribute("ActiveSaveId")
		check(type(saveId) == "string", "ActiveSaveId " .. tostring(saveId))
		local saveKey = "save_" .. saveId
		local cash = stored("CashEarned", saveKey)
		local expectedCash = if state.revenue == 0 then nil else state.revenue
		check(cash == expectedCash, string.format("CashEarned %s, revenue %s", tostring(cash), tostring(state.revenue)))
		local reputation = stored("Reputation", saveKey)
		check(
			reputation == state.reputation,
			string.format("Reputation %s, save %s", tostring(reputation), tostring(state.reputation))
		)
		local spent = call("shopLedger", { userId = R.userId }).robuxSpent
		local robux = stored("RobuxSpent", playerKey)
		local expectedRobux = if spent == 0 then nil else spent
		check(robux == expectedRobux, string.format("RobuxSpent %s, ledger %s", tostring(robux), tostring(spent)))
		local hours = stored("HoursPlayed", playerKey)
		check(
			type(hours) == "number" and hours >= before + 1,
			string.format("HoursPlayed %s, before %s", tostring(hours), tostring(before))
		)

		-- (e) an unforced collect right after is rate-limited.
		local limited = call("leaderboardCollect", { force = false })
		check(limited.skipped == "RateLimited", "unforced collect skipped: " .. tostring(limited.skipped))
		check(limited.written == 0, "unforced collect wrote " .. tostring(limited.written))

		-- (f) a refresh publishes sorted rows and the "You" attributes.
		call("leaderboardRefresh", nil)
		local folder = ReplicatedStorage:FindFirstChild("Leaderboards")
		local detail = "no published rows"
		local published = poll(function()
			local raw = folder and folder:GetAttribute("CashEarned")
			if type(raw) ~= "string" then
				detail = "CashEarned attribute " .. tostring(raw)
				return false
			end
			local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
			local rows = LeaderboardView.rows(if ok then decoded else nil)
			if #rows > Config.TopCount then
				detail = #rows .. " rows"
				return false
			end
			for index = 2, #rows do
				if rows[index].value > rows[index - 1].value then
					detail = "rows not sorted at " .. index
					return false
				end
			end
			local player = realPlayer()
			local rank = player:GetAttribute("LbCashEarnedRank")
			local hoursValue = player:GetAttribute("LbHoursPlayedValue")
			detail = string.format(
				"LbCashEarnedValue %s, LbReputationValue %s, LbHoursPlayedValue %s, LbCashEarnedRank %s",
				tostring(player:GetAttribute("LbCashEarnedValue")),
				tostring(player:GetAttribute("LbReputationValue")),
				tostring(hoursValue),
				tostring(rank)
			)
			return player:GetAttribute("LbCashEarnedValue") == state.revenue
				and player:GetAttribute("LbReputationValue") == state.reputation
				and type(hoursValue) == "number"
				and hoursValue >= before + 1
				and type(rank) == "number"
				and rank == math.floor(rank)
				and rank >= 0
				and rank <= Config.RankDepth
		end, 10)
		check(published, detail)
		return string.format(
			"cash %s, reputation %s, robux %s, hours %s (before %s); rate-limited; %s",
			tostring(cash),
			tostring(reputation),
			tostring(robux),
			tostring(hours),
			tostring(before),
			detail
		)
	end)

	addStep("63", "LEADERBOARD_BOARDS", { "62" }, function()
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		local map = world and world:FindFirstChild("Map")
		local square = map and map:FindFirstChild("Square")
		check(square ~= nil, "ChristmasMarketWorld.Map.Square is missing")
		local folder = ReplicatedStorage:FindFirstChild("Leaderboards")
		check(folder ~= nil, "ReplicatedStorage.Leaderboards is missing")
		for _, key in Config.Keys do
			local board = (square :: Instance):FindFirstChild("Board_" .. key)
			check(board ~= nil, "Board_" .. key .. " is missing")
			local count = 0
			for _, child in (board :: Instance):GetChildren() do
				if child.Name == "Screen" then
					count += 1
				end
			end
			check(count == 1, string.format("Board_%s has %d Screen children", key, count))
			check(
				(board :: Instance):GetAttribute("LeaderboardKey") == key,
				"Board_" .. key .. " LeaderboardKey " .. tostring((board :: Instance):GetAttribute("LeaderboardKey"))
			)
			local screen = (board :: Instance):FindFirstChild("Screen")
			check(screen ~= nil and screen:IsA("BasePart"), "Board_" .. key .. ".Screen is not a BasePart")
			check(
				(screen :: Instance):GetAttribute("LeaderboardScreen") == key,
				"Board_"
					.. key
					.. ".Screen LeaderboardScreen "
					.. tostring((screen :: Instance):GetAttribute("LeaderboardScreen"))
			)
			check(
				type((folder :: Instance):GetAttribute(key)) == "string",
				"Leaderboards attribute " .. key .. " is not a string"
			)
		end
		return "4 boards with screens, 4 published attributes"
	end)

	-- CM2-ONB7: the live village board and the HQ level line on the lot signs.
	addStep("63b", "VILLAGE_BOARD", { "02", "03" }, function()
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		local map = world and world:FindFirstChild("Map")
		local square = map and map:FindFirstChild("Square")
		local board = square and square:FindFirstChild("Board_Village")
		check(board ~= nil, "Board_Village is missing")
		local screens = 0
		for _, child in (board :: Instance):GetChildren() do
			if child.Name == "Screen" and child:IsA("BasePart") then
				screens += 1
			end
		end
		check(screens == 1, string.format("Board_Village has %d Screen parts", screens))
		check(
			(board :: Instance):GetAttribute("LeaderboardKey") == Config.VillageKey,
			"Board_Village LeaderboardKey " .. tostring((board :: Instance):GetAttribute("LeaderboardKey"))
		)

		local folder = ReplicatedStorage:FindFirstChild("Leaderboards")
		check(folder ~= nil, "ReplicatedStorage.Leaderboards is missing")
		local detail = "no published rows"
		local rows: { any } = {}
		local published = poll(function()
			local raw = (folder :: Instance):GetAttribute(Config.VillageKey)
			if type(raw) ~= "string" then
				detail = "Village attribute " .. tostring(raw)
				return false
			end
			local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
			rows = LeaderboardView.rows(if ok then decoded else nil)
			if #rows < 2 or #rows > Config.VillageTopCount then
				detail = #rows .. " rows"
				return false
			end
			for index = 1, #rows do
				if rows[index].rank ~= index then
					detail = "rank " .. tostring(rows[index].rank) .. " at " .. index
					return false
				end
				if index > 1 and rows[index].value > rows[index - 1].value then
					detail = "rows not sorted at " .. index
					return false
				end
			end
			return true
		end, 15)
		check(published, detail)

		-- The real player's You attributes match the published row with their rank.
		local player = realPlayer()
		local youOk = poll(function()
			local rank = player:GetAttribute("LbVillageRank")
			local value = player:GetAttribute("LbVillageValue")
			if type(rank) ~= "number" or rank < 1 or rank > #rows then
				detail = string.format("LbVillageRank %s of %d rows", tostring(rank), #rows)
				return false
			end
			detail = string.format("LbVillageValue %s, row value %s", tostring(value), tostring(rows[rank].value))
			return value == rows[rank].value
		end, 15)
		check(youOk, detail)

		-- Both occupied lot signs show the HQ level of their company.
		for _, who in { { R.plotId, R.userId }, { S.plotId, S.userId } } do
			local plot = plotFolder(who[1])
			local sign = plot and plot:FindFirstChild("LotSign")
			local boardPart = sign and sign:FindFirstChild("Board")
			local gui = boardPart and boardPart:FindFirstChild("SignFront")
			local frame = gui and gui:FindFirstChild("Frame")
			local level = frame and frame:FindFirstChild("Level")
			check(level ~= nil, "no Level label on " .. tostring(who[1]))
			local expected = snap(who[2]).progression.hqLevel
			local shown = poll(function()
				return (level :: Instance):GetAttribute("Active") == true
					and (level :: Instance):GetAttribute("HqLevel") == expected
			end, 5)
			check(
				shown,
				string.format(
					"%s Level Active %s, HqLevel %s, expected %s",
					tostring(who[1]),
					tostring((level :: Instance):GetAttribute("Active")),
					tostring((level :: Instance):GetAttribute("HqLevel")),
					tostring(expected)
				)
			)
		end
		return string.format("%d village rows; you %s; sign levels shown", #rows, detail)
	end)
end

--!strict
-- Playtest step 109 (smoke `only` and full mode): the market season flip (CM2-SEASON2-a,
-- docs/plans/CM2-SEASON2-a.md). Installed by RunPlaytest.execute after Steps/WelcomeGift. The
-- season is forced by the hook's `marketSeason` (Studio only); the server publishes it as the
-- ReplicatedStorage attribute MarketSeason and rebuilds the lots on a flip.
-- Step details:
-- `109 SEASON_FLIP` (needs 03): (a) `marketSeason{clear=true}`, one Medium Douglas Fir placed,
-- `visit` -> cash delta C, row salePrice S_c. (b) `marketSeason{force="Winter"}` -> data.season
-- Winter, attribute Winter within 5 s; 2 Medium Douglas Firs ordered, received and placed; every
-- DisplayedTree_* with SpeciesId DouglasFir has TreeArtPath Goods/FirewoodBundle and its
-- DisplayTree label reads "Firewood Bundle". (c) `visit` -> delta W == C, salePrice S_w == S_c.
-- (d) `marketSeason{clear=true}` -> attribute Christmas within 5 s, the remaining Medium Douglas
-- display has TreeArtPath Trees/DouglasFir/Medium. (d) also runs after a failure.
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local R = ctx.R
	local ReplicatedStorage = ctx.ReplicatedStorage
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local bayWith = ctx.bayWith
	local call = ctx.call
	local check = ctx.check
	local invoke = ctx.invoke
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local snap = ctx.snap
	local visit = ctx.visit
	local withNpcCleanup = ctx.withNpcCleanup

	local SPECIES = "DouglasFir"
	local GOOD_PATH = "Goods/FirewoodBundle"
	local GOOD_NAME = "Firewood Bundle"
	local TREE_PATH = "Trees/DouglasFir/Medium"
	local FLIP_SECONDS = 5

	local function setSeason(arg: any): string
		local data = call("marketSeason", arg)
		check(type(data) == "table" and type(data.season) == "string", "marketSeason returned no season")
		return data.season
	end

	local function awaitAttribute(season: string)
		local flipped = poll(function()
			return ReplicatedStorage:GetAttribute("MarketSeason") == season
		end, FLIP_SECONDS)
		check(
			flipped,
			string.format(
				"MarketSeason is %s %d s after the flip, expected %s",
				tostring(ReplicatedStorage:GetAttribute("MarketSeason")),
				FLIP_SECONDS,
				season
			)
		)
	end

	-- R's displayed Douglas Fir models.
	local function douglasDisplays(): { Model }
		local plot = plotFolder(R.plotId)
		local folder = plot and plot:FindFirstChild("DisplayedTrees")
		local list = {}
		if folder then
			for _, model in folder:GetChildren() do
				if
					model:IsA("Model")
					and string.sub(model.Name, 1, 14) == "DisplayedTree_"
					and model:GetAttribute("SpeciesId") == SPECIES
				then
					table.insert(list, model)
				end
			end
		end
		return list
	end

	local function labelText(model: Model): string?
		local gui = model:FindFirstChild("Label", true)
		local label = gui and gui:FindFirstChild("Text")
		if label and label:IsA("TextLabel") and label:GetAttribute("LabelKind") == "DisplayTree" then
			return label.Text
		end
		return nil
	end

	-- One forced sale: (cash delta, order row).
	local function sale(): (number, any)
		local before = snap(R.userId).cash
		local orderNumber = visit(R.userId, 8)
		local delta = snap(R.userId).cash - before
		local summary = invoke("customerOrders", R.userId)
		check(type(summary) == "table" and type(summary.orders) == "table", "customerOrders returned no summary")
		local row = nil
		for _, entry in summary.orders do
			if entry.orderNumber == orderNumber then
				row = entry
			end
		end
		check(row ~= nil, "no order row for #" .. tostring(orderNumber))
		check(
			type(row.salePrice) == "number" and row.salePrice > 0,
			"order #" .. tostring(orderNumber) .. " has no salePrice"
		)
		return delta, row
	end

	-- `count` Medium Douglas Firs ordered (when no bay has them), received and placed.
	local function placeTrees(count: number)
		local bay = bayWith(R.userId, count)
		if bay == nil then
			local data = orderTrees(R.userId, count)
			advance(DELIVERY_WAIT)
			awaitDelivery(R.userId, data.orderId)
			bay = bayWith(R.userId, count)
		end
		check(bay ~= nil, string.format("no bay with %d Medium Douglas Fir", count))
		for _ = 1, count do
			placeOne(R.userId, bay :: number)
		end
	end

	local function seasonFlip(): string
		-- (a) Christmas: the reference sale.
		setSeason({ clear = true })
		awaitAttribute("Christmas")
		placeTrees(1)
		local christmasDelta, christmasRow = sale()

		-- (b) Winter: goods on display.
		local forced = setSeason({ force = "Winter" })
		check(forced == "Winter", "marketSeason force Winter returned " .. forced)
		awaitAttribute("Winter")
		placeTrees(2)
		local shown = poll(function()
			local goods = 0
			for _, model in douglasDisplays() do
				if model:GetAttribute("TreeArtPath") ~= GOOD_PATH then
					return false
				end
				goods += 1
			end
			return goods >= 2
		end, FLIP_SECONDS)
		check(shown, "Winter displays are not all " .. GOOD_PATH)
		local labelled = 0
		for _, model in douglasDisplays() do
			if model:GetAttribute("Reserved") ~= true and model:GetAttribute("NpcCarried") ~= true then
				local text = labelText(model)
				check(
					text ~= nil and string.find(text, GOOD_NAME, 1, true) ~= nil,
					string.format("%s label reads %q", model.Name, tostring(text))
				)
				labelled += 1
			end
		end
		check(labelled >= 1, "no labelled Winter display")

		-- (c) Winter sale pays the Christmas cash.
		local winterDelta, winterRow = sale()
		check(
			winterRow.salePrice == christmasRow.salePrice,
			string.format("Winter salePrice %d, Christmas %d", winterRow.salePrice, christmasRow.salePrice)
		)
		check(
			winterDelta == christmasDelta,
			string.format("Winter sale cash +%d, Christmas +%d", winterDelta, christmasDelta)
		)
		return string.format("sale $%d both seasons, %d goods labelled", winterDelta, labelled)
	end

	-- (d) back to the calendar: trees again.
	local function backToTrees()
		setSeason({ clear = true })
		awaitAttribute("Christmas")
		local trees = poll(function()
			local medium = 0
			for _, model in douglasDisplays() do
				if model:GetAttribute("SizeId") == "Medium" then
					if model:GetAttribute("TreeArtPath") ~= TREE_PATH then
						return false
					end
					medium += 1
				end
			end
			return medium >= 1
		end, FLIP_SECONDS)
		check(trees, "remaining Douglas display is not " .. TREE_PATH .. " after clear")
	end

	addStep(
		"109",
		"SEASON_FLIP",
		{ "03" },
		withNpcCleanup(function(): string
			local ok, result = pcall(seasonFlip)
			local cleared, clearError = pcall(backToTrees)
			if not ok then
				error(result, 0)
			end
			if not cleared then
				error(clearError, 0)
			end
			return result
		end)
	)
end

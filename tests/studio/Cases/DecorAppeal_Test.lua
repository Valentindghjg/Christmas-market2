--!strict
-- CM2-35c: decor appeal computed live from decorPlacements (R1, R2), the boosts and the tip (R3, R5),
-- the sightseer stops and the analytics view. CM2-DECORECON-a: Market overrides, top 10 count,
-- 1 point = 1 % customers, the card's customerPercent.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local DecorAppeal = require(Shared:WaitForChild("DecorAppeal"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local SalesStats = require(Shared:WaitForChild("SalesStats"))
	local expect = t.expect

	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-9
	end

	local function entry(id: string, itemId: string, x: number?, z: number?, yaw: number?)
		return { id = id, itemId = itemId, x = x or 0, z = z or -30, yaw = yaw or 0 }
	end

	local function stateWith(list)
		local state = BusinessState.new("personal:42", 42)
		state.decorPlacements = list
		return state
	end

	local function many(itemId: string, count: number, list: { any }?)
		local out = list or {}
		for _ = 1, count do
			table.insert(out, entry("decor:" .. (#out + 1), itemId))
		end
		return out
	end

	-- A state at exactly `percent` (0, 50 or 100): LightArch points 10, Cap 80.
	local function stateAt(percent: number)
		return stateWith(many("MarketLightArch", percent * 8 // 100))
	end

	t.test("item points", function()
		expect.equal(DecorAppeal.itemPoints("MarketGiftPile"), 2)
		expect.equal(DecorAppeal.itemPoints("MarketSantaMailbox"), 6)
		expect.equal(DecorAppeal.itemPoints("MarketLightArch"), 10)
		expect.equal(DecorAppeal.itemPoints("MarketChristmasPyramid"), 15)
		expect.equal(DecorAppeal.itemPoints("AdventWreath"), 1)
		expect.equal(DecorAppeal.itemPoints("AdventSnowman"), 1)
		expect.equal(DecorAppeal.itemPoints("AdventReindeerSleigh"), 3)
		expect.equal(DecorAppeal.itemPoints("CocoaMachine"), 0)
		expect.equal(DecorAppeal.itemPoints("NoSuchDecor"), 0)
		expect.equal(DecorAppeal.itemPoints(nil), 0)
	end)

	t.test("percent", function()
		local mixed = stateWith({
			entry("decor:a", "MarketLightArch"),
			entry("decor:b", "MarketChristmasPyramid"),
		})
		expect.equal(DecorAppeal.percent(mixed), 31)
		expect.equal(DecorAppeal.percent(stateWith(many("MarketLightArch", 7))), 87)
		expect.equal(DecorAppeal.percent(stateWith(many("MarketLightArch", 9))), 100)
		expect.equal(DecorAppeal.percent(stateWith({})), 0)
		expect.equal(DecorAppeal.percent(stateWith({ entry("decor:c", "CocoaMachine") })), 0)
		local broken = BusinessState.new("personal:42", 42)
		broken.decorPlacements = "nope" :: any
		expect.equal(DecorAppeal.percent(broken), 0)
	end)

	t.test("boosts and tip", function()
		local extras = { [0] = 0, [50] = 0.40, [100] = 0.80 }
		local rates = { [0] = 0, [50] = 0.125, [100] = 0.25 }
		local tips = { [0] = 5, [50] = 12, [100] = 20 }
		for _, percent in ipairs({ 0, 50, 100 }) do
			local state = stateAt(percent)
			expect.equal(DecorAppeal.percent(state), percent)
			expect.truthy(near(DecorAppeal.extraStopping(state), extras[percent]))
			expect.truthy(near(DecorAppeal.sightseerRate(state), rates[percent]))
			expect.equal(DecorAppeal.tipFor(percent), tips[percent])
		end
		local cfg = GameConfig.DecorAppeal
		cfg.SightseersEnabled = false
		local ok, err = pcall(function()
			expect.equal(DecorAppeal.sightseerRate(stateAt(100)), 0)
			expect.truthy(near(DecorAppeal.extraStopping(stateAt(100)), 0.80))
		end)
		cfg.SightseersEnabled = true
		if not ok then
			error(err, 0)
		end
	end)

	t.test("stops", function()
		local list = {
			entry("decor:a", "MarketGiftPile", -10, -30),
			entry("decor:cocoa", "CocoaMachine", 0, -30),
			entry("decor:b", "MarketLightArch", 10, -30),
			entry("decor:c", "AdventSnowman", 20, -30),
		}
		local function ids(stops): string
			local out = {}
			for _, stop in ipairs(stops) do
				table.insert(out, stop.placementId)
			end
			return table.concat(out, ",")
		end
		expect.equal(ids(DecorAppeal.stops(list, 1, 0)), "decor:a,decor:b")
		expect.equal(ids(DecorAppeal.stops(list, 1, 1)), "decor:b,decor:c")
		expect.equal(ids(DecorAppeal.stops(list, 1, 2)), "decor:c,decor:a")
		expect.equal(ids(DecorAppeal.stops(list, 1, 3)), "decor:a,decor:b")
		expect.equal(#DecorAppeal.stops({ list[2] }, 1, 0), 0)
		expect.equal(#DecorAppeal.stops({ list[1] }, 1, 5), 1)
		expect.equal(#DecorAppeal.stops(nil, 1, 0), 0)

		-- LightArch 10 x 3 at yaw 0: 7 studs in front (+z), facing the centre.
		local arch = entry("decor:arch", "MarketLightArch", 4, -20, 0)
		local stop = DecorAppeal.stops({ arch }, 1, 0)[1]
		expect.truthy(near(stop.stand.x, 4) and near(stop.stand.z, -13))
		expect.equal(stop.face.x, 4)
		expect.equal(stop.face.z, -20)
		-- yaw 90 on a plot facing -1: front = (-1, 0).
		local turned = entry("decor:turned", "MarketLightArch", 4, -20, 90)
		local side = DecorAppeal.stops({ turned }, -1, 0)[1]
		expect.truthy(near(side.stand.x, -3) and near(side.stand.z, -20))
	end)

	t.test("view", function()
		local state = stateWith({ entry("decor:arch", "MarketLightArch") })
		SalesStats.noteSightseer(state)
		SalesStats.noteDecorVisit(state)
		SalesStats.noteTip(state, 12)
		local view = DecorAppeal.view(state)
		expect.equal(view.percent, 12)
		expect.equal(view.points, 10)
		expect.equal(view.cap, 80)
		expect.equal(view.cap, GameConfig.DecorAppeal.Cap)
		expect.equal(view.extraStoppingPercent, 10)
		expect.equal(view.sightseersToday, 1)
		expect.equal(view.visitsToday, 1)
		expect.equal(view.tipsToday, 12)
		expect.equal(view.tipsTotal, 12)

		-- A 35a-only save: no decor counters yet.
		local old = BusinessState.new("personal:42", 42)
		old.salesStats.days = { { day = 1, sold = 2, saleValue = 100, revenue = 100 } }
		local plain = DecorAppeal.view(old)
		expect.equal(plain.percent, 0)
		expect.equal(plain.sightseersToday, 0)
		expect.equal(plain.visitsToday, 0)
		expect.equal(plain.tipsToday, 0)
		expect.equal(plain.tipsTotal, 0)
	end)

	t.test("only the strongest 10 count", function()
		expect.equal(DecorAppeal.points(stateWith(many("MarketGiftPile", 12))), 20)
		local top = stateWith(many("MarketGiftPile", 1, many("MarketChristmasPyramid", 10)))
		expect.equal(DecorAppeal.points(top), 150)
		expect.equal(DecorAppeal.percent(top), 100)
		expect.truthy(near(DecorAppeal.extraStopping(top), 0.80))
		-- The weak item first in the list still loses to the 10 strong ones.
		local first = stateWith(many("MarketChristmasPyramid", 10, many("MarketGiftPile", 1)))
		expect.equal(DecorAppeal.points(first), 150)
	end)

	t.test("customer percent", function()
		expect.equal(DecorAppeal.customerPercent("MarketChristmasPyramid"), 15)
		expect.equal(DecorAppeal.customerPercent("MarketGiftPile"), 2)
		expect.equal(DecorAppeal.customerPercent("AdventWreath"), 1)
		expect.equal(DecorAppeal.customerPercent("CocoaMachine"), 10)
		expect.equal(DecorAppeal.customerPercent("NoSuchDecor"), 0)
		expect.equal(DecorAppeal.customerPercent(nil), 0)
	end)

	-- CM2-DECORECON-b: the Robux decor ladder (points = % customers), rising with the Robux price.
	t.test("premium ladder", function()
		local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
		local POINTS = {
			DecorLanternBoardwalk = 10,
			DecorFarmTruck = 12,
			DecorSnowGlobe = 13,
			DecorWorkshopElf = 13,
			DecorToyTrain = 16,
			DecorSnowMaker = 16,
			DecorFatherChristmas = 16,
			DecorPhotoCorner = 20,
			DecorVillageExpress = 25,
		}
		local ids = GameConfig.PremiumDecor.Ids
		for _, id in ipairs(ids) do
			expect.equal(DecorAppeal.itemPoints(id), POINTS[id], id)
		end
		for index = 2, #ids do
			local before = ShopConfig.byKey(ids[index - 1]) :: ShopConfig.Product
			local product = ShopConfig.byKey(ids[index]) :: ShopConfig.Product
			local pointsBefore, points = DecorAppeal.itemPoints(before.key), DecorAppeal.itemPoints(product.key)
			if product.price == before.price then
				expect.equal(points, pointsBefore, product.key)
			else
				expect.truthy(product.price > before.price and points > pointsBefore, product.key)
			end
		end
		expect.equal(DecorAppeal.customerPercent("DecorVillageExpress"), 25)
	end)
end

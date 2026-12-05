--!strict
-- CM2-SHOPAPPEAL-b: the shop cards' value lines (pure): data checks, minutes of sales, session and wait
-- numbers, the tree multiplier from config, and which cards get a line.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Economy = require(Shared:WaitForChild("Economy"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local ShopValue = require(Shared:WaitForChild("ShopValue"))
	local expect = t.expect

	local function stats(overrides: { [string]: any }?): ShopValue.Stats
		local value: { [string]: any } = {
			sessionSeconds = 600,
			windowSeconds = 600,
			windowCash = 6000,
			sessionCash = 6000,
			waitSeconds = 0,
		}
		for name, field in pairs(overrides or {}) do
			value[name] = field
		end
		return value :: any
	end

	local function product(key: string): ShopConfig.Product
		return ShopConfig.byKey(key) :: ShopConfig.Product
	end

	local BUY = { state = "Buy" }

	t.test("clean: five finite fields >= 0, else nil", function()
		local copy = ShopValue.clean(stats()) :: ShopValue.Stats
		expect.truthy(copy ~= nil)
		expect.equal(copy.windowCash, 6000)
		expect.equal(copy.waitSeconds, 0)
		expect.equal(ShopValue.clean(nil), nil)
		expect.equal(ShopValue.clean("stats"), nil)
		for _, field in ipairs({ "sessionSeconds", "windowSeconds", "windowCash", "sessionCash", "waitSeconds" }) do
			for _, bad in ipairs({ -1, 0 / 0, math.huge, -math.huge, "5" }) do
				local raw: { [string]: any } = table.clone(stats() :: any)
				raw[field] = bad
				expect.equal(ShopValue.clean(raw), nil)
			end
			local missing: { [string]: any } = table.clone(stats() :: any)
			missing[field] = nil
			expect.equal(ShopValue.clean(missing), nil)
		end
	end)

	t.test("minutes: at least minSeconds of session, sales and cash", function()
		expect.equal(ShopValue.Config.minSeconds, 180)
		expect.equal(ShopValue.salesMinutes(stats({ sessionSeconds = 179 }), 1200), nil)
		expect.equal(ShopValue.salesMinutes(stats(), 0), nil)
		expect.equal(ShopValue.salesMinutes(stats({ windowCash = 0 }), 1200), nil)
		expect.equal(ShopValue.salesMinutes(stats({ windowSeconds = 0 }), 1200), nil)
		expect.equal(ShopValue.salesMinutes(nil, 1200), nil)
		-- 600 s, $6,000: $600 a minute; $1,200 is 2 minutes.
		expect.equal(ShopValue.salesMinutes(stats(), 1200), 2)
		expect.equal(ShopValue.salesMinutes(stats({ sessionSeconds = 180 }), 1200), 2)
	end)

	t.test("rounding: at least 1 minute, hours from hoursFrom", function()
		expect.equal(ShopValue.salesMinutes(stats(), 1), 1)
		expect.equal(ShopValue.salesMinutes(stats(), 1500), 3) -- 2.5 rounds up
		-- $80 in 600 s = $8 a minute: CashPinecone ($1,200) is 150 minutes = 3 h (2.5 rounds up).
		local line = ShopValue.line(product("CashPinecone"), BUY, stats({ windowCash = 80 })) :: ShopValue.Line
		expect.equal(line.key, "shopValueHours")
		expect.equal(line.chip, "clock")
		expect.equal(line.count, 3)
		expect.equal(line.money, nil)
		local short = ShopValue.line(product("CashPinecone"), BUY, stats()) :: ShopValue.Line
		expect.equal(short.key, "shopValueMinutes")
		expect.equal(short.count, 2)
		-- 119 minutes stay minutes.
		local edge = ShopValue.line(product("CashPinecone"), BUY, stats({ windowCash = 6000 * 2 / 119 }))
		expect.equal((edge :: ShopValue.Line).key, "shopValueMinutes")
		expect.equal((edge :: ShopValue.Line).count, 119)
	end)

	t.test("session cash and wait minutes", function()
		expect.equal(ShopValue.sessionCash(stats({ sessionCash = 0.5 })), nil)
		expect.equal(ShopValue.sessionCash(stats({ sessionCash = 1.7 })), 1)
		expect.equal(ShopValue.sessionCash(stats({ sessionCash = 500 })), 500)
		expect.equal(ShopValue.sessionCash(nil), nil)
		expect.equal(ShopValue.waitMinutes(stats({ waitSeconds = 59 })), nil)
		expect.equal(ShopValue.waitMinutes(stats({ waitSeconds = 125 })), 2)
		expect.equal(ShopValue.waitMinutes(nil), nil)
	end)

	t.test("tree: typical Medium price and Douglas Fir multiple from config", function()
		local base = Economy.typicalPrice("DouglasFir", "Medium") :: number
		local count = 0
		for _, entry in ipairs(ShopConfig.Products) do
			local grant = entry.grant
			if grant ~= nil and type(grant.species) == "string" then
				count += 1
				local x, y = ShopValue.treeValue(grant.species)
				expect.equal(x, Economy.typicalPrice(grant.species, "Medium"))
				expect.equal(y, math.floor((x :: number) / base + 0.5))
			end
		end
		expect.equal(count, 5)
		local fx, fy = ShopValue.treeValue("FrostcrownFir")
		expect.equal(fx, 1740)
		expect.equal(fy, 12)
		local cx, cy = ShopValue.treeValue("CandlelightFir")
		expect.equal(cx, 2090)
		expect.equal(cy, 15)
		local dx, dy = ShopValue.treeValue("DouglasFir")
		expect.equal(dx, base)
		expect.equal(dy, 1)
		local nx, ny = ShopValue.treeValue("NoSuchTree")
		expect.equal(nx, nil)
		expect.equal(ny, nil)
		expect.equal((ShopValue.treeValue(nil)), nil)
	end)

	t.test("line: Buy cards with data only", function()
		local full = stats({ sessionCash = 1234.6, waitSeconds = 300 })
		local cashX2 = ShopValue.line(product("PassCashX2"), BUY, full) :: ShopValue.Line
		expect.equal(cashX2.key, "shopValueCashX2")
		expect.equal(cashX2.chip, "trend")
		expect.equal(cashX2.money, 1234)
		local wait = ShopValue.line(product("PassInstantDelivery"), BUY, full) :: ShopValue.Line
		expect.equal(wait.key, "shopValueWait")
		expect.equal(wait.chip, "clock")
		expect.equal(wait.count, 5)
		local tree = ShopValue.line(product("TreeFrostcrown"), BUY, nil) :: ShopValue.Line
		expect.equal(tree.key, "shopValueTree")
		expect.equal(tree.chip, "multiplier")
		expect.equal(tree.money, 1740)
		expect.equal(tree.count, 12)
		-- Hidden without data.
		expect.equal(ShopValue.line(product("CashPinecone"), BUY, nil), nil)
		expect.equal(ShopValue.line(product("PassCashX2"), BUY, stats({ sessionCash = 0 })), nil)
		expect.equal(ShopValue.line(product("PassInstantDelivery"), BUY, stats()), nil)
		-- Not a Buy card.
		for _, state in ipairs({ "Owned", "ComingSoon" }) do
			expect.equal(ShopValue.line(product("TreeFrostcrown"), { state = state }, full), nil)
			expect.equal(ShopValue.line(product("PassCashX2"), { state = state }, full), nil)
		end
		-- No line for decor, Starter, boosts or the other passes.
		for _, key in ipairs({
			"DecorSnowGlobe",
			"StarterPack",
			"BoostCashX2",
			"BoostRested",
			"PassVip",
			"EventDecorPack",
		}) do
			expect.equal(ShopValue.line(product(key), BUY, full), nil)
		end
	end)
end

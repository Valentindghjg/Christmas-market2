-- Market season by server time (CM2-SEASON2-a, docs/plans/CM2-SEASON2-a.md): calendar windows,
-- readiness, the Studio force and the shipped config. Pure; runs in Studio and headless.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local BusinessState = require(Shared.BusinessState)
	local GameConfig = require(Shared.GameConfig)
	local MarketSeason = require(Shared.MarketSeason)
	local expect = t.expect

	local WINTER_AT = 1798243200 -- 2026-12-26 00:00 UTC

	-- Every case leaves the module season cleared, also on failure.
	local function test(name: string, fn: () -> ())
		t.test(name, function()
			local ok, err = pcall(fn)
			MarketSeason.setCurrent(nil)
			if not ok then
				error(err, 0)
			end
		end)
	end

	test("scheduled flips at the Winter switch", function()
		expect.equal(MarketSeason.scheduled(WINTER_AT - 1), "Christmas")
		expect.equal(MarketSeason.scheduled(WINTER_AT), "Winter")
		expect.equal(MarketSeason.scheduled(0), "Christmas")
		expect.equal(MarketSeason.scheduled(2 ^ 40), "Winter")
	end)

	test("scheduled falls back on bad times", function()
		expect.equal(MarketSeason.scheduled(0 / 0), "Christmas")
		expect.equal(MarketSeason.scheduled(math.huge), "Christmas")
		expect.equal(MarketSeason.scheduled(-math.huge), "Christmas")
		expect.equal(MarketSeason.scheduled("x"), "Christmas")
		expect.equal(MarketSeason.scheduled(nil), "Christmas")
	end)

	test("active waits for readiness", function()
		expect.equal(MarketSeason.active(WINTER_AT, false), "Christmas")
		expect.equal(MarketSeason.active(WINTER_AT, true), "Winter")
		expect.equal(MarketSeason.active(0, true), "Christmas")
	end)

	test("force wins over calendar and readiness", function()
		expect.equal(MarketSeason.active(0, false, "Winter"), "Winter")
		expect.equal(MarketSeason.active(WINTER_AT, true, "Christmas"), "Christmas")
		expect.equal(MarketSeason.active(0, true, "Spring"), "Christmas")
		expect.equal(MarketSeason.active(WINTER_AT, true, "Spring"), "Winter")
	end)

	test("config ships Winter off", function()
		local config = GameConfig.MarketSeason
		expect.equal(config.WinterEnabled, false)
		expect.equal(config.Default, "Christmas")
		expect.equal(config.Windows[2].id, "Winter")
		expect.equal(config.Windows[2].startsAt, WINTER_AT)
		expect.equal(config.RefreshSeconds, 5)
		expect.equal(config.GoodsScale.Small, 0.8)
		expect.equal(config.GoodsScale.Medium, 1.0)
		expect.equal(config.GoodsScale.Large, 1.25)
	end)

	test("current follows setCurrent", function()
		MarketSeason.setCurrent("Winter")
		expect.equal(MarketSeason.current(), "Winter")
		MarketSeason.setCurrent(nil)
		expect.equal(MarketSeason.current(), "Christmas")
		MarketSeason.setCurrent("Bad")
		expect.equal(MarketSeason.current(), "Christmas")
	end)

	-- SEASON2 adds no schema (S4); 33 is CM2-REBIRTH's, the chain head SEASON2 merges onto.
	test("schema stays 33", function()
		expect.equal(BusinessState.SCHEMA_VERSION, 33)
	end)
end

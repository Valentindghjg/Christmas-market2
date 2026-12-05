--!strict
-- Playtest step 91 (full mode): the cash decor shop (CM2-DECO1, docs/plans/CM2-DECO1.md). Installed
-- by RunPlaytest.execute right after Steps/Events. Drives the real player R through Decor.Buy with
-- the shop gate forced by `decorGate` (Studio only); prices and the crate cap come from the server.
-- `91 DECOR_SHOP` (needs 03): (a) customers paused, gate closed (CM2-DECO3: `decorGate {open = false}`,
-- since with Enabled true and the art present a cleared gate is open): summary `decorShop.items` empty,
-- GiftPile `UnknownItem`, cash unchanged. (b) gate open: 9 rows in config order. (c) cash 1999:
-- GiftPile `InsufficientFunds`, cash 1999. (d) cash 100000: GiftPile bought (cash 98000, crate +1);
-- the same request ID is `DuplicateRequest`; Pyramid bought (cash 8000, crate +1). (e) an extra
-- `price` field is `UnexpectedField`. (f) after `flush` and `rejoin` cash 8000 and both crate
-- counts are kept. The gate override is always cleared afterwards. CM2-DECORECON-a prices:
-- GiftPile $2,000, Pyramid $90,000.
return function(ctx: any)
	local HttpService = ctx.HttpService
	local R = ctx.R
	local act = ctx.act
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local rejoin = ctx.rejoin
	local snap = ctx.snap

	local GIFT = "MarketGiftPile"
	local PYRAMID = "MarketChristmasPyramid"
	local IDS = {
		"MarketGiftPile",
		"MarketSnowyBench",
		"MarketFirewoodStack",
		"MarketSkateSign",
		"MarketSantaMailbox",
		"MarketLanternRow",
		"MarketLightArch",
		"MarketCarouselHorse",
		"MarketChristmasPyramid",
	}

	local function codeOf(response: any): string
		return tostring(type(response) == "table" and response.errorCode or response)
	end

	local function newId(): string
		return "deco1_" .. HttpService:GenerateGUID(false)
	end

	local function buy(payload: any, requestId: string?): any
		return act(R.userId, "Decor.Buy", payload, requestId or newId())
	end

	local function refused(response: any, expected: string, label: string)
		local code = codeOf(response)
		check(code == expected, string.format("%s returned %s, expected %s", label, code, expected))
	end

	local function bought(response: any, label: string)
		check(type(response) == "table" and response.ok == true, label .. " failed: " .. codeOf(response))
	end

	local function gate(arg: any)
		check(call("decorGate", arg) == true, "decorGate did not apply")
	end

	local function rows(): { any }
		local shop = actOk(R.userId, "Company.GetSummary", {}).decorShop
		check(type(shop) == "table" and type(shop.items) == "table", "summary has no decorShop.items")
		return shop.items
	end

	local function cash(): number
		return snap(R.userId).cash
	end

	local function crate(id: string): number
		local inventory = snap(R.userId).decorInventory
		return if type(inventory) == "table" then inventory[id] or 0 else 0
	end

	local function body(): string
		-- (a) gate closed: nothing listed, nothing sold.
		call("pauseCustomers", true)
		gate({ open = false }) -- CM2-DECO3: Enabled is true, so a cleared gate with art is open
		check(#rows() == 0, string.format("summary lists %d decor rows with the gate closed", #rows()))
		local before = cash()
		refused(buy({ itemId = GIFT }), "UnknownItem", "buy with the gate closed")
		check(cash() == before, "cash moved with the gate closed")

		-- (b) gate open: the 9 rows in config order.
		gate({ open = true })
		local listed = rows()
		check(#listed == #IDS, string.format("summary lists %d decor rows, expected %d", #listed, #IDS))
		for index, id in IDS do
			local row = listed[index]
			check(
				type(row) == "table" and row.id == id,
				string.format("row %d is %s, expected %s", index, tostring(row and row.id), id)
			)
		end

		-- (c) not enough cash.
		call("setProgression", { userId = R.userId, cash = 1999 })
		refused(buy({ itemId = GIFT }), "InsufficientFunds", "GiftPile with $1999")
		check(cash() == 1999, string.format("cash %d after a refused buy, expected 1999", cash()))

		-- (d) bought once per request ID.
		call("setProgression", { userId = R.userId, cash = 100000 })
		local giftBefore, pyramidBefore = crate(GIFT), crate(PYRAMID)
		local requestId = newId()
		bought(buy({ itemId = GIFT }, requestId), "GiftPile buy")
		check(cash() == 98000, string.format("cash %d after GiftPile, expected 98000", cash()))
		check(crate(GIFT) == giftBefore + 1, "GiftPile crate count did not rise by 1")
		refused(buy({ itemId = GIFT }, requestId), "DuplicateRequest", "GiftPile replay")
		check(cash() == 98000, "cash moved on a replay")
		check(crate(GIFT) == giftBefore + 1, "GiftPile crate count moved on a replay")
		bought(buy({ itemId = PYRAMID }), "Pyramid buy")
		check(cash() == 8000, string.format("cash %d after Pyramid, expected 8000", cash()))
		check(crate(PYRAMID) == pyramidBefore + 1, "Pyramid crate count did not rise by 1")

		-- (e) forged fields never pass.
		refused(buy({ itemId = GIFT, price = 1 }), "UnexpectedField", "buy with a price")
		check(cash() == 8000, "cash moved on a forged payload")

		-- (f) the purchases survive a rejoin.
		call("flush", nil)
		rejoin(R.userId)
		check(cash() == 8000, string.format("cash %d after rejoin, expected 8000", cash()))
		check(crate(GIFT) == giftBefore + 1, "GiftPile crate count lost on rejoin")
		check(crate(PYRAMID) == pyramidBefore + 1, "Pyramid crate count lost on rejoin")
		return "gate closed: 0 rows, UnknownItem; open: 9 rows; $1999 refused; GiftPile -$2000 once, "
			.. "Pyramid -$90000, price refused, kept after rejoin"
	end

	addStep("91", "DECOR_SHOP", { "03" }, function()
		local ok, result = pcall(body)
		pcall(call, "decorGate", { clear = true })
		if not ok then
			error(result, 0)
		end
		return result
	end)
end

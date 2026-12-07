--!strict
-- CM2-OFFERPOP: the pure gate, candidate list, rotation and icons of the rotating offer popup.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local OfferRotation = require(Shared:WaitForChild("OfferRotation"))
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local expect = t.expect

	local function state(overrides: { [string]: any }?): OfferRotation.GateState
		local base: any = {
			companyReady = true,
			hasPlot = true,
			tutorialStep = "Done",
			modal = nil,
			baseLayer = false,
			computerOpen = false,
			modeBar = false,
		}
		for key, value in pairs(overrides or {}) do
			base[key] = value
		end
		return base
	end

	t.test("gate order and reasons", function()
		expect.equal(OfferRotation.gate(state()), "Show")
		expect.equal(OfferRotation.gate(state({ companyReady = false })), "NotReady")
		expect.equal(OfferRotation.gate(state({ hasPlot = false })), "NoLot")
		expect.equal(OfferRotation.gate(state({ tutorialStep = "Order" })), "Tutorial")
		expect.equal(OfferRotation.gate(state({ modal = "Shop" })), "Modal")
		expect.equal(OfferRotation.gate(state({ baseLayer = true })), "BaseLayer")
		expect.equal(OfferRotation.gate(state({ computerOpen = true })), "Computer")
		expect.equal(OfferRotation.gate(state({ tutorialStep = "Skipped" })), "Show")
		-- A missing step (nil) cannot be set through the override table: build the state directly.
		local noStep: OfferRotation.GateState = {
			companyReady = true,
			hasPlot = true,
			tutorialStep = nil,
			modal = nil,
			baseLayer = false,
			computerOpen = false,
			modeBar = false,
		}
		expect.equal(OfferRotation.gate(noStep), "Tutorial")
		-- The first reason in the order wins.
		local all = { tutorialStep = "Order", modal = "Shop", baseLayer = true, computerOpen = true }
		expect.equal(
			OfferRotation.gate(state({ companyReady = false, hasPlot = false, tutorialStep = "Order" })),
			"NotReady"
		)
		expect.equal(OfferRotation.gate(state({ hasPlot = false, tutorialStep = "Order", modal = "Shop" })), "NoLot")
		expect.equal(OfferRotation.gate(state(all)), "Tutorial")
		expect.equal(OfferRotation.gate(state({ modal = "Shop", baseLayer = true, computerOpen = true })), "Modal")
		expect.equal(OfferRotation.gate(state({ baseLayer = true, computerOpen = true })), "BaseLayer")
	end)

	-- CM2-SHOPAPPEAL-a: an open mode bar (layout, decor place, stocking, break area) holds offers back.
	t.test("gate Mode", function()
		expect.equal(OfferRotation.gate(state({ modeBar = true })), "Mode")
		expect.equal(OfferRotation.gate(state({ computerOpen = true, modeBar = true })), "Computer")
		expect.equal(OfferRotation.gate(state({ baseLayer = true, modeBar = true })), "BaseLayer")
		expect.equal(OfferRotation.gate(state({ modeBar = false })), "Show")
	end)

	t.test("candidates skip zero IDs, not ready and not buyable", function()
		local catalog: { any } = {}
		for _, product in ipairs(ShopConfig.Products) do
			table.insert(catalog, { key = product.key, state = "Buy" })
		end
		local expected = {
			"StarterPack",
			"PassCashX2",
			"PassReputationX2",
			"PassInstantDelivery",
			"PassVip",
			"CashPinecone",
			"CashSleigh",
			"CashCabin",
			"CashVillage",
			"CashMountain",
			"BoostCashX2",
			"BoostRested",
			-- CM2-ROBUXID
			"TreeFrostcrown",
			"TreeHollyberry",
			"EventTreeCandlelight",
			"EventTreeStarlight",
			"EventTreeSnowberry",
			"EventDecorPack",
			-- CM2-DECORECON-ID: the 9 premium decor with their PC-44 IDs.
			"DecorLanternBoardwalk",
			"DecorFarmTruck",
			"DecorSnowGlobe",
			"DecorWorkshopElf",
			"DecorToyTrain",
			"DecorSnowMaker",
			"DecorFatherChristmas",
			"DecorPhotoCorner",
			"DecorVillageExpress",
		}
		local found = OfferRotation.candidates(ShopConfig.Products, catalog)
		expect.equal(table.concat(found, ","), table.concat(expected, ","))

		-- A ready product without a Roblox ID (0) is never offered.
		local fake: ShopConfig.Product = {
			key = "FakeZeroId",
			category = "Cash",
			kind = "Product",
			id = 0,
			price = 10,
			ready = true,
			perPlayer = false,
			grant = {},
		}
		local withFake: { ShopConfig.Product } = { fake }
		for _, product in ipairs(ShopConfig.Products) do
			table.insert(withFake, product)
		end
		table.insert(catalog, { key = "FakeZeroId", state = "Buy" })
		expect.equal(#OfferRotation.candidates(withFake, catalog), #expected)

		-- Owned and Coming soon are not buyable.
		local partial: { any } = {
			{ key = "StarterPack", state = "Owned" },
			{ key = "PassCashX2", state = "ComingSoon" },
			{ key = "PassVip", state = "Buy" },
		}
		expect.equal(table.concat(OfferRotation.candidates(ShopConfig.Products, partial), ","), "PassVip")

		expect.equal(#OfferRotation.candidates(ShopConfig.Products, nil), 0)
		expect.equal(#OfferRotation.candidates({}, catalog), 0)

		-- CM2-VIP: the VIP guest is bought only at his prompt, even with a real ID.
		local vip = table.clone(ShopConfig.byKey("VipGuest") :: ShopConfig.Product)
		vip.id = 1010
		local vipList = OfferRotation.candidates({ vip }, { { key = "VipGuest", state = "Buy" } })
		expect.equal(#vipList, 0)
		expect.equal(table.find(found, "VipGuest"), nil)
	end)

	t.test("rotates and wraps", function()
		local list = { "A", "B", "C" }
		expect.equal(OfferRotation.nextKey(list, nil), "A")
		expect.equal(OfferRotation.nextKey(list, "A"), "B")
		expect.equal(OfferRotation.nextKey(list, "B"), "C")
		expect.equal(OfferRotation.nextKey(list, "C"), "A")
		expect.equal(OfferRotation.nextKey(list, "Gone"), "A")
		expect.equal(OfferRotation.nextKey({}, nil), nil)
		expect.equal(OfferRotation.nextKey({}, "A"), nil)
	end)

	t.test("config and icons", function()
		expect.equal(ShopConfig.Offer.intervalSeconds, 300)
		expect.equal(ShopConfig.Offer.showSeconds, 20)
		-- CM2-SHOPAPPEAL-a: the moment budget (240 OWNER DECIDED) and the design values.
		local offer = ShopConfig.Offer
		expect.equal(offer.budgetSeconds, 240)
		expect.equal(offer.rotationSeconds, 300)
		expect.equal(offer.afterPurchaseSeconds, 60)
		expect.equal(offer.pendingSeconds, 30)
		expect.equal(offer.busyQueue, 6)
		expect.equal(offer.pollSeconds, 10)
		expect.equal(offer.getCashSeconds, 6)
		expect.equal(table.concat(offer.triggers, ","), "Shortfall,Busy,Tired,Starter,OrderList,Rotation")
		-- Amendment 1: each Shortfall pack per HQ level is a Cash product.
		expect.equal(table.concat(offer.shortfallByHq, ","), "CashPinecone,CashSleigh,CashCabin")
		for _, key in ipairs(offer.shortfallByHq) do
			local product = ShopConfig.byKey(key)
			expect.truthy(product ~= nil and product.category == "Cash")
		end
		expect.equal(OfferRotation.icon("Starter"), "gift")
		expect.equal(OfferRotation.icon("Passes"), "shop")
		expect.equal(OfferRotation.icon("Cash"), "cash")
		expect.equal(OfferRotation.icon("Boosts"), "clock")
		expect.equal(OfferRotation.icon("Event"), "shop")
		expect.equal(OfferRotation.icon("Unknown"), "shop")
	end)

	-- CM2-AUDITFIX1a: the post-tutorial order and the centre toast hold offers back.
	t.test("after tutorial and toast", function()
		expect.equal(OfferRotation.gate(state({ afterTutorial = true })), "AfterTutorial")
		expect.equal(OfferRotation.gate(state({ tutorialStep = "Order", afterTutorial = true })), "Tutorial")
		expect.equal(OfferRotation.gate(state({ afterTutorial = true, modal = "Shop" })), "AfterTutorial")
		expect.equal(OfferRotation.gate(state({ afterTutorial = false })), "Show")
		expect.equal(OfferRotation.gate(state({ toastOpen = true })), "Toast")
		expect.equal(OfferRotation.gate(state({ toastOpen = true, modal = "Shop" })), "Modal")
		expect.equal(OfferRotation.gate(state({ toastOpen = true, baseLayer = true })), "BaseLayer")
		expect.equal(OfferRotation.gate(state({ toastOpen = true, computerOpen = true })), "Computer")
		expect.equal(OfferRotation.gate(state({ toastOpen = true, modeBar = true })), "Mode")
		expect.equal(OfferRotation.gate(state({ toastOpen = true, afterTutorial = true })), "AfterTutorial")
		expect.equal(OfferRotation.gate(state({ toastOpen = false })), "Show")
		-- Fields nil: the old results.
		expect.equal(OfferRotation.gate(state()), "Show")
		expect.equal(OfferRotation.gate(state({ modal = "Shop" })), "Modal")
		expect.equal(OfferRotation.gate(state({ tutorialStep = "Order" })), "Tutorial")
	end)
end

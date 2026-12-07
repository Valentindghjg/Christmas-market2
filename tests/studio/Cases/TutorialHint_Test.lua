--!strict
-- CM2-TUT5: the pure tutorial sub-hint table (shared/TutorialHint.lua, plan step 7); one test per
-- group of rows, every row checked.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local TutorialHint = require(Shared:WaitForChild("TutorialHint"))
	local expect = t.expect

	local function check(input: any, key: string?, world: string?, gui: string?, bar: boolean)
		local hint = TutorialHint.pick(input)
		expect.equal(hint.key, key)
		expect.equal(hint.world, world)
		expect.equal(hint.gui, gui)
		expect.equal(hint.bar, bar)
	end

	t.test("hides outside the active steps and under other panels", function()
		for _, step in { "Done", "Skipped", "Shop" } do
			check({ step = step }, nil, nil, nil, false)
		end
		check({}, nil, nil, nil, false)
		check({ step = "Done", held = "LotManager" }, nil, nil, nil, false)
		for _, step in { "Order", "Stock", "Checkout", "Net", "Load" } do
			check({ step = step, held = "Shop" }, nil, nil, nil, false)
		end
	end)

	t.test("the Lot Manager points at the supplier or its close button", function()
		check({ step = "Order", held = "LotManager" }, "tutorialOrderCart", nil, "Supplier", true) -- CM2-AUDITFIX1b
		check({ step = "Stock", held = "LotManager", hasBayTrees = true }, nil, nil, "CloseLotManager", false)
		check({ step = "Stock", held = "LotManager", hasArriving = true }, nil, nil, "CloseLotManager", false)
		for _, step in { "Checkout", "Net", "Load" } do
			check({ step = step, held = "LotManager" }, nil, nil, "CloseLotManager", false)
		end
	end)

	t.test("Order leads to the computer, its prompt and the Lot Manager button", function()
		check({ step = "Order" }, "tutorialOrderMore", "Computer", nil, true) -- CM2-TUTDROP
		check({ step = "Order", nearComputer = true }, "tutorialComputerPrompt", "Computer", nil, true)
		check(
			{ step = "Order", computerOpen = true, nearComputer = true },
			"tutorialOrder",
			nil,
			"LotManagerButton",
			true
		)
		-- Stocking held on another step: the step's row without the world pointer.
		check({ step = "Order", held = "Stocking" }, "tutorialOrderMore", nil, nil, true)
		check(
			{ step = "Order", held = "Stocking", computerOpen = true },
			"tutorialOrder",
			nil,
			"LotManagerButton",
			true
		)
	end)

	t.test("Stock leads to the bay, its prompt and placing", function()
		check({ step = "Stock", held = "Stocking" }, "tutorialPlace", nil, nil, true)
		check({ step = "Stock", hasBayTrees = true }, "tutorialStock", "Bay", nil, true)
		check({ step = "Stock", hasBayTrees = true, nearBay = true }, "tutorialStockPrompt", "Bay", nil, true)
		check({ step = "Stock", hasArriving = true }, "tutorialDelivery", "ArrivingBay", nil, true)
		check({ step = "Stock", hasBayTrees = true, hasArriving = true }, "tutorialStock", "Bay", nil, true)
	end)

	t.test("Checkout waits at the counter, then checks out", function()
		check({ step = "Checkout" }, "tutorialCheckoutWait", "Counter", nil, true)
		check({ step = "Checkout", customerAtCounter = true }, "tutorialCheckout", "Counter", nil, true)
		check({ step = "Checkout", held = "Stocking", customerAtCounter = true }, "tutorialCheckout", nil, nil, true)
	end)

	-- CM2-AUDITFIX1b (A-01): after "Return tree" no tree is left on the lot.
	t.test("checkout without a lot tree", function()
		check({ step = "Checkout", hasLotTree = false, hasBayTrees = true }, "tutorialStock", "Bay", nil, true)
		check(
			{ step = "Checkout", hasLotTree = false, hasBayTrees = true, nearBay = true },
			"tutorialStockPrompt",
			"Bay",
			nil,
			true
		)
		check({ step = "Checkout", hasBayTrees = true }, "tutorialCheckoutWait", "Counter", nil, true)
		check({ step = "Checkout", hasLotTree = false }, "tutorialCheckoutWait", "Counter", nil, true)
		check(
			{ step = "Checkout", hasLotTree = true, hasBayTrees = true },
			"tutorialCheckoutWait",
			"Counter",
			nil,
			true
		)
		check(
			{ step = "Checkout", customerAtCounter = true, hasLotTree = false, hasBayTrees = true },
			"tutorialCheckout",
			"Counter",
			nil,
			true
		)
	end)

	-- CM2-AUDITFIX1b Amendment 1 (B-06c): a customer waits but the player stands far away.
	t.test("checkout far away", function()
		check(
			{ step = "Checkout", customerAtCounter = true, nearCounter = false },
			"tutorialCheckoutGo",
			"Counter",
			nil,
			true
		)
		check(
			{ step = "Checkout", customerAtCounter = true, nearCounter = true },
			"tutorialCheckout",
			"Counter",
			nil,
			true
		)
	end)

	-- CM2-AUDITFIX1b (A-02): no "trees are coming" when nothing is on the way.
	t.test("stock with nothing coming", function()
		check({ step = "Stock" }, "tutorialOrderMore", "Computer", nil, true)
		check({ step = "Stock", nearComputer = true }, "tutorialComputerPrompt", "Computer", nil, true)
		check(
			{ step = "Stock", computerOpen = true, nearComputer = true },
			"tutorialOrder",
			nil,
			"LotManagerButton",
			true
		)
		check({ step = "Stock", held = "LotManager" }, "tutorialOrderCart", nil, "Supplier", true)
	end)

	-- CM2-AUDITFIX1b (A-07): the open order window names what to do.
	t.test("order window has a sentence", function()
		check({ step = "Order", held = "LotManager" }, "tutorialOrderCart", nil, "Supplier", true)
	end)

	-- CM2-AUDITFIX1b (C-03): the post-tutorial stock coach and its throttle.
	t.test("coach", function()
		local config = { displayAtMost = 2, showSeconds = 20, cooldownSeconds = 90 }
		local function input(overrides: any): any
			local base = { phase = "Free", blocked = false, hasBayTrees = true, nearBay = false, displayTrees = 0 }
			for key, value in overrides do
				base[key] = value
			end
			return base
		end
		local function fresh(): any
			return { shownSince = nil, cooldownUntil = 0 }
		end
		local function expectHint(hint: any, key: string?, world: string?, bar: boolean)
			expect.equal(hint.key, key)
			expect.equal(hint.world, world)
			expect.equal(hint.gui, nil)
			expect.equal(hint.bar, bar)
		end

		expectHint(TutorialHint.coach(input({}), fresh(), 0, config), "tutorialCoachStock", "Bay", true)
		expectHint(
			TutorialHint.coach(input({ nearBay = true }), fresh(), 0, config),
			"tutorialStockPrompt",
			"Bay",
			true
		)
		expectHint(
			TutorialHint.coach(input({ displayTrees = 2 }), fresh(), 0, config),
			"tutorialCoachStock",
			"Bay",
			true
		)
		for _, phase in { "Toast", "Tutorial", "Done", "Goal" } do
			expectHint(TutorialHint.coach(input({ phase = phase }), fresh(), 0, config), nil, nil, false)
		end
		expectHint(TutorialHint.coach(input({ blocked = true }), fresh(), 0, config), nil, nil, false)
		expectHint(TutorialHint.coach(input({ displayTrees = 3 }), fresh(), 0, config), nil, nil, false)
		expectHint(TutorialHint.coach(input({ hasBayTrees = false }), fresh(), 0, config), nil, nil, false)

		-- Shown from 0 to 19.9, hidden at 20 and at 109.9, shown again at 110.
		local state = fresh()
		for _, now in { 0, 10, 19.9 } do
			expectHint(TutorialHint.coach(input({}), state, now, config), "tutorialCoachStock", "Bay", true)
		end
		expectHint(TutorialHint.coach(input({}), state, 20, config), nil, nil, false)
		expect.equal(state.cooldownUntil, 110)
		expectHint(TutorialHint.coach(input({}), state, 109.9, config), nil, nil, false)
		expectHint(TutorialHint.coach(input({}), state, 110, config), "tutorialCoachStock", "Bay", true)
		expect.equal(state.shownSince, 110)

		-- A lost condition ends the showing and starts the cooldown; a hidden coach starts none.
		local lost = fresh()
		TutorialHint.coach(input({}), lost, 0, config)
		expectHint(TutorialHint.coach(input({ blocked = true }), lost, 5, config), nil, nil, false)
		expect.equal(lost.shownSince, nil)
		expect.equal(lost.cooldownUntil, 95)
		expectHint(TutorialHint.coach(input({}), lost, 94.9, config), nil, nil, false)
		expectHint(TutorialHint.coach(input({}), lost, 95, config), "tutorialCoachStock", "Bay", true)
		local idle = fresh()
		TutorialHint.coach(input({ phase = "Toast" }), idle, 5, config)
		expect.equal(idle.cooldownUntil, 0)
		expectHint(TutorialHint.coach(input({}), idle, 6, config), "tutorialCoachStock", "Bay", true)
	end)

	t.test("Net and Load lead from the pick-up tree through the machine to the car", function()
		for _, step in { "Net", "Load" } do
			check({ step = step, carrying = true }, "tutorialNet", "NetMachine", nil, true)
			check({ step = step, carrying = true, nearMachine = true }, "tutorialNetHold", "NetMachine", nil, true)
			check(
				{ step = step, carrying = true, carriedNetted = true, hasPickupTree = true },
				"tutorialLoad",
				"Car",
				nil,
				true
			)
			check({ step = step, hasPickupTree = true }, "tutorialPickUp", "PickupTree", nil, true)
			check({ step = step, held = "Stocking", carrying = true }, "tutorialNet", nil, nil, true)
		end
		check({ step = "Net" }, "tutorialNet", "NetMachine", nil, true)
		check({ step = "Load" }, "tutorialLoad", nil, nil, true)
	end)

	-- CM2-TUTDROP: the GUI arrow's side and clamps (666x374 phone landscape).
	t.test("arrowPlacement goes right, else left, else below, inside the screen", function()
		local W, H, SIZE, GAP, MARGIN = 666, 374, 56, 4, 4
		local function place(x: number, y: number, w: number, h: number)
			return TutorialHint.arrowPlacement({ x = x, y = y, w = w, h = h }, W, H, SIZE, GAP, MARGIN)
		end
		-- Right fits: beside the target, centred vertically.
		local right = place(100, 100, 120, 40)
		expect.equal(right.side, "right")
		expect.equal(right.x, 224)
		expect.equal(right.y, 92)
		-- At the right edge: left of the target.
		local left = place(560, 100, 100, 40)
		expect.equal(left.side, "left")
		expect.equal(left.x, 500)
		expect.equal(left.y, 92)
		-- Both sides blocked by a wide target: below, x centred and clamped.
		local below = place(20, 100, 620, 40)
		expect.equal(below.side, "below")
		expect.equal(below.x, 302)
		expect.equal(below.y, 144)
		local clampedRight = place(0, 100, 1300, 40)
		expect.equal(clampedRight.side, "below")
		expect.equal(clampedRight.x, W - SIZE - MARGIN)
		local clampedLeft = place(-600, 100, 1210, 40)
		expect.equal(clampedLeft.side, "below")
		expect.equal(clampedLeft.x, MARGIN)
		-- y clamped at the top and at the bottom.
		local top = place(100, -30, 120, 20)
		expect.equal(top.side, "right")
		expect.equal(top.y, MARGIN)
		local bottom = place(100, 360, 120, 40)
		expect.equal(bottom.side, "right")
		expect.equal(bottom.y, H - SIZE - MARGIN)
		local belowBottom = place(20, 330, 620, 40)
		expect.equal(belowBottom.side, "below")
		expect.equal(belowBottom.y, H - SIZE - MARGIN)
		-- A screen smaller than the arrow keeps it at the margin.
		local tiny = TutorialHint.arrowPlacement({ x = 0, y = 0, w = 10, h = 10 }, 40, 40, SIZE, GAP, MARGIN)
		expect.equal(tiny.side, "below")
		expect.equal(tiny.x, MARGIN)
		expect.equal(tiny.y, MARGIN)
	end)

	t.test("scrollDelta moves a scrolled-out item into view with padding", function()
		expect.equal(TutorialHint.scrollDelta(100, 140, 50, 300, 12), 0)
		expect.equal(TutorialHint.scrollDelta(50, 300, 50, 300, 12), 0)
		expect.equal(TutorialHint.scrollDelta(20, 60, 50, 300, 12), -42)
		expect.equal(TutorialHint.scrollDelta(280, 340, 50, 300, 12), 52)
	end)
end

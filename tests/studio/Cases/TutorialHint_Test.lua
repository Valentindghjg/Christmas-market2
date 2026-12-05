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
		check({ step = "Order", held = "LotManager" }, nil, nil, "Supplier", false)
		for _, step in { "Stock", "Checkout", "Net", "Load" } do
			check({ step = step, held = "LotManager" }, nil, nil, "CloseLotManager", false)
		end
	end)

	t.test("Order leads to the computer, its prompt and the Lot Manager button", function()
		check({ step = "Order" }, "tutorialComputer", "Computer", nil, true)
		check({ step = "Order", nearComputer = true }, "tutorialComputerPrompt", "Computer", nil, true)
		check(
			{ step = "Order", computerOpen = true, nearComputer = true },
			"tutorialOrder",
			nil,
			"LotManagerButton",
			true
		)
		-- Stocking held on another step: the step's row without the world pointer.
		check({ step = "Order", held = "Stocking" }, "tutorialComputer", nil, nil, true)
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
		check({ step = "Stock" }, "tutorialDelivery", nil, nil, true)
	end)

	t.test("Checkout waits at the counter, then checks out", function()
		check({ step = "Checkout" }, "tutorialCheckoutWait", "Counter", nil, true)
		check({ step = "Checkout", customerAtCounter = true }, "tutorialCheckout", "Counter", nil, true)
		check({ step = "Checkout", held = "Stocking", customerAtCounter = true }, "tutorialCheckout", nil, nil, true)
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
end

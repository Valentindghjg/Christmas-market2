--!strict
-- CM2-LAYOUTCAM: the overhead camera's pure maths and state machine.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local LayoutView = require(Shared:WaitForChild("LayoutView"))
	local expect = t.expect

	-- Every lot corner must land inside the area between the insets.
	local function cornersInside(width: number, height: number, insetBottom: number)
		local config = LayoutView.CONFIG
		local view = { width = width, height = height, fov = 70, insetBottom = insetBottom }
		local side = config.SideInsetScale * width
		local top = config.TopInsetScale * height
		local bottom = math.clamp(insetBottom, 0, config.MaxBottomScale * height)
		for _, level in ipairs({ 0, 6 }) do
			local frame = LayoutView.frame(level, view)
			local bounds = LayoutView.bounds(level)
			for _, x in ipairs({ bounds.minX, bounds.maxX }) do
				for _, z in ipairs({ bounds.minZ, bounds.maxZ }) do
					local px, py = LayoutView.project(frame, view, x, z)
					local tolerance = 0.5
					expect.truthy(px >= side - tolerance and px <= width - side + tolerance)
					expect.truthy(py >= top - tolerance and py <= height - bottom + tolerance)
				end
			end
		end
	end

	local function run(state: string, events: { string })
		local actions: { string } = {}
		for _, event in ipairs(events) do
			local nextState, list = LayoutView.step(state :: any, event :: any)
			state = nextState
			for _, action in ipairs(list) do
				table.insert(actions, action)
			end
		end
		return state, actions
	end

	local function count(list: { string }, name: string): number
		local total = 0
		for _, action in ipairs(list) do
			if action == name then
				total += 1
			end
		end
		return total
	end

	t.test("bounds per level", function()
		local zero = LayoutView.bounds(0)
		expect.equal(zero.minX, -40)
		expect.equal(zero.maxX, 40)
		expect.equal(zero.minZ, -27)
		expect.equal(zero.maxZ, 27)
		expect.equal(LayoutView.bounds(2).minZ, -43)
		expect.equal(LayoutView.bounds(99).minZ, -75)
		expect.equal(LayoutView.bounds(-1).minZ, -27)
		expect.equal(LayoutView.bounds(0 / 0).minZ, -27)
	end)

	t.test("corners at 1564x730", function()
		cornersInside(1564, 730, 150)
	end)

	t.test("corners at 666x374", function()
		cornersInside(666, 374, 125)
	end)

	t.test("height clamps", function()
		local config = LayoutView.CONFIG
		local tall = LayoutView.frame(6, { width = 1564, height = 730, fov = 70, insetBottom = 1000 })
		expect.truthy(tall.height == tall.height and tall.height <= config.MaxHeight)
		expect.truthy(tall.height < math.huge)
		local wide = LayoutView.frame(0, { width = 1564, height = 730, fov = 170, insetBottom = 150 })
		expect.equal(wide.height, config.MinHeight)
	end)

	t.test("enter", function()
		local state, actions = LayoutView.step("Idle", "enter")
		expect.equal(state, "Entering")
		expect.equal(table.concat(actions, ","), "save,lockControls,tweenIn")
		local again, none = LayoutView.step("Entering", "enter")
		expect.equal(again, "Entering")
		expect.equal(#none, 0)
	end)

	t.test("exit then restore", function()
		local state, actions = LayoutView.step("Overhead", "exit")
		expect.equal(state, "Leaving")
		expect.equal(table.concat(actions, ","), "tweenOut")
		state, actions = LayoutView.step("Leaving", "tweenDone")
		expect.equal(state, "Idle")
		expect.equal(table.concat(actions, ","), "restore,unlockControls")
		state, actions = LayoutView.step("Entering", "tweenDone")
		expect.equal(state, "Overhead")
		expect.equal(#actions, 0)
		state, actions = LayoutView.step("Entering", "exit")
		expect.equal(state, "Leaving")
		expect.equal(table.concat(actions, ","), "cancelTween,tweenOut")
	end)

	t.test("exitNow", function()
		for _, from in ipairs({ "Entering", "Leaving" }) do
			local state, actions = LayoutView.step(from :: any, "exitNow")
			expect.equal(state, "Idle")
			expect.equal(table.concat(actions, ","), "cancelTween,restore,unlockControls")
		end
		local state, actions = LayoutView.step("Overhead", "exitNow")
		expect.equal(state, "Idle")
		expect.equal(table.concat(actions, ","), "restore,unlockControls")
		for _, event in ipairs({ "exit", "exitNow", "tweenDone" }) do
			local same, none = LayoutView.step("Idle", event :: any)
			expect.equal(same, "Idle")
			expect.equal(#none, 0)
		end
	end)

	t.test("re-enter, balance", function()
		local state, actions = LayoutView.step("Leaving", "enter")
		expect.equal(state, "Entering")
		expect.equal(table.concat(actions, ","), "cancelTween,tweenIn")
		local endState, all = run("Idle", { "enter", "tweenDone", "exit", "tweenDone" })
		expect.equal(endState, "Idle")
		expect.equal(count(all, "lockControls"), 1)
		expect.equal(count(all, "unlockControls"), 1)
		endState, all = run("Idle", { "enter", "exitNow" })
		expect.equal(endState, "Idle")
		expect.equal(count(all, "lockControls"), 1)
		expect.equal(count(all, "unlockControls"), 1)
	end)

	t.test("hint key (CM2-LAYOUT5)", function()
		expect.equal(LayoutView.hintKey(true, true, true), "layoutEmpty")
		expect.equal(LayoutView.hintKey(true, false, true), "layoutHintSelected")
		expect.equal(LayoutView.hintKey(false, false, true), "layoutHintTap")
		expect.equal(LayoutView.hintKey(false, false, false), "layoutHintClick")
		-- CM2-RC10-FULLFIX: a selected HQ gets its own hint.
		expect.equal(LayoutView.hintKey(true, false, true, true), "layoutHintHq")
		expect.equal(LayoutView.hintKey(true, false, false, false), "layoutHintSelected")
	end)

	t.test("bar buttons (CM2-LAYOUT5)", function()
		local unit, done = LayoutView.barButtons(406, 6, 160)
		expect.equal(unit, 86)
		expect.equal(done, 129)
		expect.truthy(3 * unit + done + 3 * 6 <= 406)
		unit, done = LayoutView.barButtons(1000, 6, 160)
		expect.equal(unit, 160)
		expect.equal(done, 240)
		unit, done = LayoutView.barButtons(0, 6, 160)
		expect.equal(unit, 0)
		expect.equal(done, 0)
	end)

	t.test("pick reasons (CM2-LAYOUT5)", function()
		expect.equal(LayoutView.pickReason("Own"), nil)
		expect.equal(LayoutView.pickReason("Fixed"), "layoutReasonFixed")
		expect.equal(LayoutView.pickReason("Other"), "layoutReasonNotYours")
		expect.equal(LayoutView.pickReason("Ground"), "layoutReasonGround")
		expect.equal(LayoutView.pickReason("Outside"), "layoutReasonOutside")
		expect.equal(LayoutView.pickReason("Busy"), "layoutReasonBusy")
	end)

	t.test("glow pulse (CM2-LAYOUT5)", function()
		expect.truthy(math.abs(LayoutView.glowFill(0) - 0.475) <= 1e-6)
		expect.truthy(math.abs(LayoutView.glowFill(0.3) - 0.2) <= 1e-6)
		expect.truthy(math.abs(LayoutView.glowFill(0.9) - 0.75) <= 1e-6)
	end)

	-- CM2-LAYOUTFREE-b2: each fixture model is its own selection.
	t.test("fixtureId maps plot children (CM2-LAYOUTFREE-a)", function()
		local names = {
			StarterSalesTent = "Stand",
			CheckoutCounter = "Checkout",
			CheckoutCounter_2 = "Checkout2",
			CheckoutCounter_3 = "Checkout3",
			NettingMachine = "Netting",
			BreakArea = "breakArea",
		}
		for name, id in pairs(names) do
			expect.equal(LayoutView.fixtureId(name), id)
			expect.equal(LayoutView.fixtureModelName(id), name)
		end
		expect.equal(LayoutView.fixtureId("Decor"), nil)
		expect.equal(LayoutView.fixtureId("ReceivingBays"), nil)
		expect.equal(LayoutView.fixtureId(""), nil)
	end)

	t.test("canPutAway refuses fixtures (CM2-LAYOUTFREE-a)", function()
		for _, id in ipairs(LayoutView.FIXTURE_ORDER) do
			expect.equal(LayoutView.canPutAway(id), false)
		end
		expect.equal(LayoutView.canPutAway(nil), false)
		expect.equal(LayoutView.canPutAway("p1"), true)
		expect.equal(LayoutView.hintKey(true, false, false, true), "layoutHintHq")
	end)

	-- CM2-LAYOUTFREE-b2: the bar header of each fixture.
	t.test("titleKey names each fixture", function()
		expect.equal(LayoutView.titleKey("Stand"), "layoutHqTitle")
		local key, number = LayoutView.titleKey("Checkout3")
		expect.equal(key, "layoutCheckoutTitle")
		expect.equal(number, 3)
		expect.equal(LayoutView.titleKey("Netting"), "landNetTitle")
		expect.equal(LayoutView.titleKey("breakArea"), "breakAreaTitle")
	end)
end

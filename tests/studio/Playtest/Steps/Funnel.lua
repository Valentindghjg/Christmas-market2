--!strict
-- Playtest step 80 (full mode): the onboarding funnel (CM2-ONB1, docs/plans/CM2-ONB1.md).
-- Installed by RunPlaytest.execute after Steps/Tutorial (it uses npcVisit from Steps/Npc). The
-- step drives a never-offered player through a new save, the tutorial and the first sale, and
-- reads the funnel calls from the hook's `funnelLog` (the real AnalyticsService is not readable).
-- CM2-ONB3: everything runs on SAVE_T, which starts with the starter trees in bay 1. CM2-TUT5: the
-- order is Order -> Stock -> Checkout -> Net -> Load (11 onboarding steps). CM2-TUTDROP: Stock ->
-- Checkout -> First sale -> Net -> Load -> Order -> Tutorial done.
return function(ctx: any)
	local GameConfig = ctx.GameConfig
	local R = ctx.R
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local findOrder = ctx.findOrder
	local net = ctx.net
	local npcSnapshot = ctx.npcSnapshot
	local npcVisit = ctx.npcVisit
	local orderPart = ctx.orderPart
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local playSave = ctx.playSave
	local poll = ctx.poll
	local prompt = ctx.prompt
	local saveActOk = ctx.saveActOk
	local serveCounter = ctx.serveCounter
	local snap = ctx.snap
	local teleport = ctx.teleport
	local withNpcCleanup = ctx.withNpcCleanup

	local OnboardingFunnel = require(
		game:GetService("ServerScriptService")
			:WaitForChild("Server")
			:WaitForChild("Services")
			:WaitForChild("OnboardingFunnel")
	)

	-- The calls of one funnel, oldest first.
	local function entriesOf(funnel: string): { any }
		local entries = {}
		for _, entry in call("funnelLog", { userId = R.userId }) do
			if entry.funnel == funnel then
				table.insert(entries, entry)
			end
		end
		return entries
	end

	-- Within `seconds` the funnel has logged onboarding steps up to `count`.
	local function awaitOnboarding(count: number, context: string)
		local reached = poll(function()
			return #entriesOf("Onboarding") >= count
		end, 5)
		check(reached, string.format("%s: %d onboarding steps, expected %d", context, #entriesOf("Onboarding"), count))
	end

	local function checkingOutOnPlot(): boolean
		for _, entry in npcSnapshot().visits do
			if entry.plotId == R.plotId and entry.state == "CheckingOut" then
				return true
			end
		end
		return false
	end

	local function funnelFlow(): string
		-- 1. Leftovers of an earlier run; the player counts as never offered a tutorial.
		deleteLeftover(ctx.SAVE_T)
		call("tutorialOffer", { userId = R.userId, offered = false })
		call("funnelReset", { userId = R.userId })

		-- 2. A new save: Joined, Save chosen, Plot chosen, At own lot, Tutorial: Stock (CM2-TUTDROP).
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		saveActOk("Save.Plots", { saveId = saveId })
		playSave(saveId)
		awaitOnboarding(5, "after the first play")
		-- Placing a starter tree reaches Tutorial: Checkout.
		placeOne(R.userId, 1)
		awaitOnboarding(6, "after stocking")

		-- 3. Another save and back add nothing.
		local logged = #entriesOf("Onboarding")
		playSave(ctx.saveA)
		local afterSwitch = #entriesOf("Onboarding")
		check(afterSwitch == logged, string.format("playing a second save logged %d new entries", afterSwitch - logged))
		playSave(saveId)
		local afterBack = #entriesOf("Onboarding")
		check(afterBack == logged, string.format("playing the save again logged %d new entries", afterBack - logged))

		-- The first sale reaches First sale (7) and Tutorial: Net (8).
		npcVisit(8)
		check(
			poll(checkingOutOnPlot, 120 + GameConfig.Customers.Npc.BrowseMaxSeconds),
			string.format(
				"no customer CheckingOut on the plot within %d s",
				120 + GameConfig.Customers.Npc.BrowseMaxSeconds
			)
		)
		local served = serveCounter()
		check(served == "served", "counter checkout returned " .. served)
		awaitOnboarding(8, "after the sale")
		-- Carrying (unless the checkout handed it over) and netting reach Tutorial: Load (9).
		local newest: number? = nil
		for _, order in snap(R.userId).customerOrders do
			if newest == nil or order.orderNumber > newest then
				newest = order.orderNumber
			end
		end
		check(newest ~= nil, "no open customer order after the sale")
		local n = newest :: number
		if findOrder(snap(R.userId), n).carried ~= true then
			check(
				poll(function()
					return orderPart(R.plotId, "PickupTree_" .. n) ~= nil
				end, 3),
				"PickupTree_" .. n .. " missing within 3 s"
			)
			teleport(orderPart(R.plotId, "PickupTree_" .. n))
			prompt("carry", n)
		end
		net(n)
		awaitOnboarding(9, "after netting")
		-- Loading the car reaches Tutorial: Order (10).
		teleport(orderPart(R.plotId, "CustomerCar_" .. n))
		prompt("load", n)
		awaitOnboarding(10, "after loading")
		-- The order finishes the tutorial (11) and logs the first-session funnel.
		orderTrees(R.userId, 1)
		awaitOnboarding(11, "after the order")

		-- 4. Onboarding 1..11 in order with the step names; the first-session funnel logged once.
		local onboarding = entriesOf("Onboarding")
		check(#onboarding == 11, "onboarding has " .. #onboarding .. " entries, expected 11")
		for index, entry in onboarding do
			local step = OnboardingFunnel.Steps[index]
			check(
				entry.step == index and entry.name == step.name and entry.ok == true,
				string.format(
					"onboarding entry %d is %s %s ok=%s",
					index,
					tostring(entry.step),
					tostring(entry.name),
					tostring(entry.ok)
				)
			)
		end
		check(#entriesOf("FirstSession") == 1, "FirstSession has " .. #entriesOf("FirstSession") .. " entries")
		playSave(ctx.saveA)
		deleteLeftover(ctx.SAVE_T)
		return "onboarding 1..11 in order, FirstSession 1"
	end
	addStep("80", "FUNNEL_FLOW", { "03" }, withNpcCleanup(funnelFlow))
end

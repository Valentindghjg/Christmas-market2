--!strict
-- Playtest step 80 (full mode): the onboarding funnel (CM2-ONB1, docs/plans/CM2-ONB1.md).
-- Installed by RunPlaytest.execute after Steps/Tutorial (it uses npcVisit from Steps/Npc). The
-- step drives a never-offered player through a new save, the tutorial and the first sale, and
-- reads the funnel calls from the hook's `funnelLog` (the real AnalyticsService is not readable).
return function(ctx: any)
	local DELIVERY_WAIT = ctx.DELIVERY_WAIT
	local GameConfig = ctx.GameConfig
	local R = ctx.R
	local addStep = ctx.addStep
	local advance = ctx.advance
	local awaitDelivery = ctx.awaitDelivery
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local npcSnapshot = ctx.npcSnapshot
	local npcVisit = ctx.npcVisit
	local orderTrees = ctx.orderTrees
	local placeOne = ctx.placeOne
	local playSave = ctx.playSave
	local poll = ctx.poll
	local saveActOk = ctx.saveActOk
	local serveCounter = ctx.serveCounter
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

		-- 2. A new save: Joined, Save chosen, Plot chosen, At own lot, Tutorial: Order.
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		saveActOk("Save.Plots", { saveId = saveId })
		playSave(saveId)
		awaitOnboarding(5, "after the first play")
		-- The first order reaches Tutorial: Stock and the first-session funnel.
		orderTrees(R.userId, 1)
		awaitOnboarding(6, "after the first order")
		check(#entriesOf("FirstSession") == 1, "FirstSession has " .. #entriesOf("FirstSession") .. " entries")

		-- 3. Another save adds nothing; the tutorial runs on it to the first sale.
		local logged = #entriesOf("Onboarding")
		playSave(ctx.saveA)
		local afterSwitch = #entriesOf("Onboarding")
		check(afterSwitch == logged, string.format("playing a second save logged %d new entries", afterSwitch - logged))
		call("tutorialSet", { userId = R.userId, step = "Stock" })
		local data = orderTrees(R.userId, 1)
		advance(DELIVERY_WAIT)
		awaitDelivery(R.userId, data.orderId)
		placeOne(R.userId, data.bay)
		awaitOnboarding(7, "after stocking")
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
		awaitOnboarding(9, "after the sale")

		-- 4. Onboarding 1..9 in order with the step names; the first-session funnel logged once.
		local onboarding = entriesOf("Onboarding")
		check(#onboarding == 9, "onboarding has " .. #onboarding .. " entries, expected 9")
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
		deleteLeftover(ctx.SAVE_T)
		return "onboarding 1..9 in order, FirstSession 1"
	end
	addStep("80", "FUNNEL_FLOW", { "03" }, withNpcCleanup(funnelFlow))
end

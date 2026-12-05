--!strict
-- Playtest step 106 (full mode): a save with ids of a newer build loads, plays and saves
-- (CM2-SAVETOLERANT, docs/plans/CM2-SAVETOLERANT.md Amendments 1 and 2). Installed by
-- RunPlaytest.execute after Steps/HqMove (it uses npcVisit and ensureDouglas).
-- `106 SAVE_TOLERANT` (needs 03): (1) `saveTolerance {op = "inject"}` ok; within 10 s the player's
-- ActiveSaveId is the save and PlotId the one before the hook, else FAIL "not back on the plot".
-- (2) `read`: the five held entries and `crateHas == false`, else FAIL "held missing: <key>"; no
-- StudioFutureFir tree, bay or supplier order on the plot or in the snapshot. (3) one Medium
-- Douglas Fir, one npcVisit sold, cash rises. (4) `flush`, `rejoin`, `read`: the held table deep-equals
-- step 2's, else FAIL "held changed after rejoin". The playtester checks the client output for
-- errors. Cleanup always: back on Playtest A when the player has no save, then `clear` (back on
-- the plot, then `read` has no held) and the pause state.
return function(ctx: any)
	local GameConfig = ctx.GameConfig
	local R = ctx.R
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local ensureDouglas = ctx.ensureDouglas
	local npcVisit = ctx.npcVisit
	local playSave = ctx.playSave
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local rejoin = ctx.rejoin
	local serveCounter = ctx.serveCounter
	local snap = ctx.snap
	local withNpcCleanup = ctx.withNpcCleanup

	local BACK_WAIT = 10
	local FUTURE_SPECIES = "StudioFutureFir"

	local function player(): Player
		local p = ctx.player
		check(p ~= nil, "no player in the session")
		return p :: Player
	end

	-- Runs the edit op and waits until the player is back on the same save and plot.
	local function editAndReturn(op: string)
		local saveId = player():GetAttribute("ActiveSaveId")
		local plotId = player():GetAttribute("PlotId")
		call("saveTolerance", { userId = R.userId, op = op })
		check(
			poll(function()
				return player():GetAttribute("ActiveSaveId") == saveId and player():GetAttribute("PlotId") == plotId
			end, BACK_WAIT),
			"not back on the plot"
		)
	end

	local function read(): any
		return call("saveTolerance", { userId = R.userId, op = "read" })
	end

	-- nil when a and b are deeply equal, else the first differing path ("held.decor.StudioFutureDecor").
	-- Key order plays no part: both sides' keys are walked.
	local function deepSame(a: any, b: any, path: string): string?
		if type(a) ~= type(b) then
			return path
		end
		if type(a) ~= "table" then
			return if a == b then nil else path
		end
		for key, value in a do
			local diff = deepSame(value, b[key], path .. "." .. tostring(key))
			if diff ~= nil then
				return diff
			end
		end
		for key in b do
			if a[key] == nil then
				return path .. "." .. tostring(key)
			end
		end
		return nil
	end

	-- FAIL "held missing: <key>" for the first held entry that is not there.
	local function checkHeld(data: any)
		local held = if type(data) == "table" and type(data.held) == "table" then data.held else {}
		local function part(name: string): any
			return if type(held[name]) == "table" then held[name] else {}
		end
		local placed = part("placedDecor")[1]
		local checks = {
			{ "decor", part("decor").StudioFutureDecor == 2 },
			{ "placedDecor", type(placed) == "table" and placed.id == "studio-future-1" },
			{ "trees", part("trees")["studio-future-tree"] ~= nil },
			{ "supplierOrders", part("supplierOrders")["studio-future-order"] ~= nil },
			{ "boosts", part("boosts").StudioFutureBoost == 60 },
			{ "crateHas", data.crateHas == false },
		}
		for _, entry in checks do
			check(entry[2], "held missing: " .. entry[1])
		end
	end

	-- No StudioFutureFir tree, bay or supplier order in the snapshot or on the plot.
	local function checkNoFutureWorld()
		local snapshot = snap(R.userId)
		for _, placement in snapshot.placements do
			check(placement.speciesId ~= FUTURE_SPECIES, "StudioFutureFir tree on the lot")
		end
		for _, bay in snapshot.bays do
			check(bay.speciesId ~= FUTURE_SPECIES, "StudioFutureFir Receiving row")
		end
		for _, order in snapshot.pendingOrders do
			check(order.orderId ~= "studio-future-order", "StudioFutureFir supplier order live")
		end
		local plot = plotFolder(R.plotId)
		if plot ~= nil then
			for _, descendant in plot:GetDescendants() do
				check(
					string.find(descendant.Name, "StudioFuture", 1, true) == nil
						and descendant:GetAttribute("SpeciesId") ~= FUTURE_SPECIES,
					"StudioFutureFir model on the plot: " .. descendant:GetFullName()
				)
			end
		end
	end

	local function body(): string
		-- 1. Inject; back on the plot.
		ctx.phase("1 inject")
		call("pauseCustomers", true)
		editAndReturn("inject")

		-- 2. Held in the stored record; nothing of it in the world.
		ctx.phase("2 read")
		local first = read()
		checkHeld(first)
		checkNoFutureWorld()

		-- 3. Play: one sale, cash rises.
		ctx.phase("3 play")
		ensureDouglas(1)
		local before = snap(R.userId)
		npcVisit(8)
		local limit = 120 + GameConfig.Customers.Npc.BrowseMaxSeconds
		local sold = poll(function()
			serveCounter()
			return snap(R.userId).sales > before.sales
		end, limit)
		check(sold, string.format("no sale within %d s after npcVisit(8)", limit))
		local after = snap(R.userId)
		check(after.cash > before.cash, string.format("cash %d -> %d after the sale", before.cash, after.cash))

		-- 4. Saved and rejoined: held unchanged.
		ctx.phase("4 rejoin")
		call("flush", nil)
		rejoin(R.userId)
		local again = read()
		local diff = deepSame(first.held, again.held, "held")
		check(
			diff == nil,
			ctx.clip(
				string.format(
					"held changed after rejoin: %s (before %s, after %s)",
					tostring(diff),
					tostring(first.json),
					tostring(again.json)
				)
			)
		)
		return string.format("held kept over inject, sale (cash %d -> %d) and rejoin", before.cash, after.cash)
	end

	-- Cleanup: re-plays Playtest A when a failed replay stranded the player, then clears the held
	-- entries (back on the plot, nothing held); nil or the failure text.
	local function cleanup(): string?
		local ok, result = pcall(function()
			if player():GetAttribute("ActiveSaveId") == nil then
				playSave(ctx.saveA)
			end
			editAndReturn("clear")
			local data = read()
			check(data.held == nil, "held left after clear")
		end)
		pcall(call, "pauseCustomers", true)
		return if ok then nil else tostring(result)
	end

	local function saveTolerantStep(): string
		local ok, result = pcall(body)
		local cleanupError = cleanup()
		if not ok then
			error(result, 0)
		end
		if cleanupError ~= nil then
			error("cleanup: " .. cleanupError, 0)
		end
		return result
	end

	addStep("106", "SAVE_TOLERANT", { "03" }, withNpcCleanup(saveTolerantStep))
end

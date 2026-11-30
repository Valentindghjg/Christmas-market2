--!strict
-- Playtest step 81 (full mode): the server start flow (CM2-KID1, docs/plans/CM2-KID1.md).
-- Installed by RunPlaytest.execute right after Steps/Funnel. The step runs on the server and
-- checks server state only (no PlayerGui reads); the client UI (lot tap, glows, join pad) is
-- checked by hand (plan "Playtest" M1-M4).
-- Step details (CM2-KID1):
-- `81 START_FLOW` in `Steps/StartFlow.lua`: 1. the hook `startPlayer` leaves "Playtest A" and runs
-- the server start; within 20 s the player resumes the same save with 0 taps (`CompanyReady`,
-- `ActiveSaveId` unchanged, no `StartPickSaveId`, no `CompanyError`) and the Onboarding funnel
-- logs 1 "Joined", 2 "Save chosen", 3 "Plot chosen", 4 "At own lot" after `funnelReset`.
-- 2. a fresh save "Playtest K" with the hook `startPick` sets `StartPickSaveId` at once; the real
-- client auto-claims the nearest free lot within `AutoClaimSeconds + 6` s (`ActiveSaveId == K`,
-- `CompanyReady`, a plot other than the shadow's, `StartPickSaveId` cleared). 3. "Playtest A" is
-- played back and "Playtest K" deleted.
return function(ctx: any)
	local R = ctx.R
	local S = ctx.S
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local playSave = ctx.playSave
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local saveActOk = ctx.saveActOk

	local SAVE_K = "Playtest K"
	local ONBOARDING_NAMES = { "Joined", "Save chosen", "Plot chosen", "At own lot" }

	-- The Onboarding funnel calls of the player, oldest first.
	local function onboardingEntries(): { any }
		local entries = {}
		for _, entry in call("funnelLog", { userId = R.userId }) do
			if entry.funnel == "Onboarding" then
				table.insert(entries, entry)
			end
		end
		return entries
	end

	addStep("81", "START_FLOW", { "03" }, function()
		-- 1. A returning player resumes the last save with 0 taps.
		local before = realPlayer():GetAttribute("ActiveSaveId")
		check(type(before) == "string", "the player has no active save before the start")
		call("funnelReset", { userId = R.userId })
		call("startPlayer", { userId = R.userId })
		local resumed = poll(function()
			local current = realPlayer()
			return current:GetAttribute("CompanyReady") == true
				and current:GetAttribute("ActiveSaveId") == before
				and current:GetAttribute("StartPickSaveId") == nil
				and current:GetAttribute("CompanyError") == nil
		end, 20)
		local now = realPlayer()
		check(
			resumed,
			string.format(
				"no resume within 20 s: ActiveSaveId %s, CompanyReady %s, StartPickSaveId %s, CompanyError %s",
				tostring(now:GetAttribute("ActiveSaveId")),
				tostring(now:GetAttribute("CompanyReady")),
				tostring(now:GetAttribute("StartPickSaveId")),
				tostring(now:GetAttribute("CompanyError"))
			)
		)
		local logged = poll(function()
			return #onboardingEntries() >= #ONBOARDING_NAMES
		end, 5)
		check(logged, string.format("%d onboarding steps, expected %d", #onboardingEntries(), #ONBOARDING_NAMES))
		local entries = onboardingEntries()
		for index, name in ONBOARDING_NAMES do
			local entry = entries[index]
			check(
				entry ~= nil and entry.step == index and entry.name == name,
				string.format(
					"onboarding entry %d is %s %s, expected %s",
					index,
					tostring(entry and entry.step),
					tostring(entry and entry.name),
					name
				)
			)
		end
		R.plotId = realPlayer():GetAttribute("PlotId")

		-- 2. A first-time save asks for a lot; the client auto-claims the nearest free one.
		deleteLeftover(SAVE_K)
		local saveK = saveActOk("Save.Create", { name = SAVE_K }).saveId
		call("startPick", { userId = R.userId, saveId = saveK })
		check(realPlayer():GetAttribute("StartPickSaveId") == saveK, "StartPickSaveId is not the fresh save")
		local claimed = poll(function()
			local current = realPlayer()
			return current:GetAttribute("ActiveSaveId") == saveK
				and current:GetAttribute("CompanyReady") == true
				and current:GetAttribute("PlotId") ~= S.plotId
				and current:GetAttribute("StartPickSaveId") == nil
		end, ctx.GameConfig.Start.AutoClaimSeconds + 6)
		local plotId = realPlayer():GetAttribute("PlotId")
		check(
			claimed,
			string.format(
				"no auto-claim within %d s: ActiveSaveId %s, PlotId %s, StartPickSaveId %s",
				ctx.GameConfig.Start.AutoClaimSeconds + 6,
				tostring(realPlayer():GetAttribute("ActiveSaveId")),
				tostring(plotId),
				tostring(realPlayer():GetAttribute("StartPickSaveId"))
			)
		)

		-- 3. "Playtest A" back, then cleanup.
		playSave(ctx.saveA)
		deleteLeftover(SAVE_K)
		return string.format("resume 0 taps, funnel 1..4, auto-claim %s", tostring(plotId))
	end)
end

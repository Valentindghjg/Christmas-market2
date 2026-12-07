--!strict
-- Playtest steps 120-126 (full mode): the CM2-AUDIT1 fixes (docs/plans/CM2-AUDITFIX1a.md to 1f).
-- Installed by RunPlaytest.execute after Steps/StarterBoost.
--
-- `120 POST_TUTORIAL_ORDER` (CM2-AUDITFIX1a; needs 02a; budget 120 s): a fresh SAVE_T at Stock;
-- the server fires the starterBoostToast notify (the client holds it), skips the tutorial, waits
-- 25 s and sets ServerStorage `PlaytestPopupLogReady` = true; then back to save A, SAVE_T deleted.
-- Client checks (MCP, hook "popuplog"): about 2 s after the skip `phase` "Done" or "Goal" and
-- `held` "starterBoostToast"; after the step the log order is done, goal (at >= 5.0),
-- toast:starterBoostToast (at >= 11.0), any daily/offer/community at >= 17.0, no toast:* between
-- goal and 11.0. Hook "goalcard" while the starter toast is up: `visible` false. Amendment 1: the
-- result names DailyClaimable at the skip; when true the log has `daily:afterTutorial` at >= 17.0,
-- a `daily:load` entry after the skip is a FAIL; when false no daily entry is expected.
return function(ctx: any)
	local R = ctx.R
	local actOk = ctx.actOk
	local addStep = ctx.addStep
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local playSave = ctx.playSave
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local saveActOk = ctx.saveActOk
	local snap = ctx.snap
	local ServerStorage = ctx.ServerStorage

	local notify = ctx.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify") :: RemoteEvent

	local ORDER_WAIT = 25
	local READY = "PlaytestPopupLogReady"

	local function popupBody(): string
		-- A fresh save starts the tutorial at Stock.
		deleteLeftover(ctx.SAVE_T)
		local saveId = saveActOk("Save.Create", { name = ctx.SAVE_T }).saveId
		playSave(saveId)
		local tutorial = snap(R.userId).tutorial
		local step = if type(tutorial) == "table" then tutorial.step else nil
		check(step == "Stock", ctx.SAVE_T .. ": tutorial step " .. tostring(step) .. ", expected Stock")
		check(
			poll(function()
				return realPlayer():GetAttribute("TutorialStep") == "Stock"
			end, 2),
			ctx.SAVE_T .. ": TutorialStep " .. tostring(realPlayer():GetAttribute("TutorialStep")) .. ", expected Stock"
		)

		-- The starter toast arrives during the tutorial (the client holds it), then the skip.
		notify:FireClient(realPlayer(), { key = "starterBoostToast" })
		local dailyClaimable = realPlayer():GetAttribute("DailyClaimable") == true
		actOk(R.userId, "Tutorial.Skip", {})
		check(
			poll(function()
				return realPlayer():GetAttribute("TutorialStep") == "Skipped"
			end, 2),
			"after Tutorial.Skip: TutorialStep " .. tostring(realPlayer():GetAttribute("TutorialStep"))
		)
		task.wait(ORDER_WAIT)
		ServerStorage:SetAttribute(READY, true)
		return string.format(
			"SAVE_T Stock, starterBoostToast fired, skipped (DailyClaimable %s), waited %d s (order by hook)",
			tostring(dailyClaimable),
			ORDER_WAIT
		)
	end

	addStep("120", "POST_TUTORIAL_ORDER", { "02a" }, function(): string
		ServerStorage:SetAttribute(READY, nil)
		local ok, result = pcall(popupBody)
		-- Back to the main save; the test save goes (also on failure).
		pcall(playSave, ctx.saveA)
		pcall(deleteLeftover, ctx.SAVE_T)
		if not ok then
			error(result, 0)
		end
		return result
	end)
end

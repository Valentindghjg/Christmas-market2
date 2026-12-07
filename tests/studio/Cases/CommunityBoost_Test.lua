--!strict
-- CM2-COMMBOOST: the pure community-boost guard, group check and pop-up gate (shared/CommunityBoost.lua).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local CommunityBoost = require(Shared:WaitForChild("CommunityBoost"))
	local expect = t.expect

	t.test("guard values", function()
		for _, good in { 0, 1733200000 } :: { any } do
			expect.truthy(CommunityBoost.isGuard(good))
		end
		expect.truthy(CommunityBoost.isGuard(nil))
		for _, bad in { -1, 1.5, 0 / 0, math.huge, "x" } :: { any } do
			expect.falsy(CommunityBoost.isGuard(bad))
		end
	end)

	t.test("inGroups", function()
		expect.truthy(CommunityBoost.inGroups({ { Id = 5 } }, 5))
		expect.falsy(CommunityBoost.inGroups({ { Id = 6 } }, 5))
		expect.falsy(CommunityBoost.inGroups(nil, 5))
		expect.falsy(CommunityBoost.inGroups({ { Id = 0 } }, 0))
		expect.falsy(CommunityBoost.inGroups({ "x" }, 5))
	end)

	local function state(overrides: { [string]: any }): any
		local s: any = {
			groupId = 140777119,
			claimed = false,
			shown = false,
			playSeconds = 720,
			threshold = 720,
			companyReady = true,
			hasPlot = true,
			tutorialStep = "Done",
			modal = nil,
			baseLayer = false,
			computerOpen = false,
		}
		for key, value in pairs(overrides) do
			s[key] = value
		end
		return s
	end

	t.test("popupGate order", function()
		expect.equal(CommunityBoost.popupGate(state({ groupId = 0, claimed = true })), "NoGroup")
		local noGroup = state({})
		noGroup.groupId = nil
		expect.equal(CommunityBoost.popupGate(noGroup), "NoGroup")
		expect.equal(CommunityBoost.popupGate(state({ claimed = true, shown = true })), "Claimed")
		expect.equal(CommunityBoost.popupGate(state({ shown = true, playSeconds = 0 })), "Shown")
		expect.equal(CommunityBoost.popupGate(state({ playSeconds = 719, tutorialStep = "Intro" })), "Waiting")
		expect.equal(CommunityBoost.popupGate(state({ tutorialStep = "Intro", modal = "Shop" })), "Tutorial")
		expect.equal(CommunityBoost.popupGate(state({ modal = "Shop" })), "Modal")
		expect.equal(CommunityBoost.popupGate(state({})), "Show")
	end)

	t.test("popupGate mode bar (CM2-HOTFIX3)", function()
		expect.equal(CommunityBoost.popupGate(state({ modeBar = true })), "Mode")
		expect.equal(CommunityBoost.popupGate(state({ computerOpen = true, modeBar = true })), "Computer")
		expect.equal(CommunityBoost.popupGate(state({ modeBar = false })), "Show")
	end)

	-- CM2-AUDITFIX1a: 4 min (base-chat ruling 2026-12-07), then the post-tutorial order and the toast.
	t.test("forwards the new gates", function()
		local GameConfig = require(Shared:WaitForChild("GameConfig"))
		local threshold = GameConfig.CommunityBoost.PopupAfterSeconds
		expect.equal(threshold, 240)
		expect.equal(
			CommunityBoost.popupGate(
				state({ playSeconds = threshold - 1, threshold = threshold, afterTutorial = true })
			),
			"Waiting"
		)
		expect.equal(
			CommunityBoost.popupGate(state({ playSeconds = threshold, threshold = threshold, afterTutorial = true })),
			"AfterTutorial"
		)
		expect.equal(
			CommunityBoost.popupGate(state({ playSeconds = threshold, threshold = threshold, toastOpen = true })),
			"Toast"
		)
		expect.equal(CommunityBoost.popupGate(state({ playSeconds = threshold, threshold = threshold })), "Show")
	end)
end

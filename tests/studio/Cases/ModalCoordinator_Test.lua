--!strict
return function(t)
	local ModalCoordinator =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ModalCoordinator"))
	local expect = t.expect

	t.test("claim closes the other holder", function()
		local modals = ModalCoordinator.new()
		local a, b = 0, 0
		modals.claim("LotManager", function()
			a += 1
		end)
		modals.claim("Team", function()
			b += 1
		end)
		expect.equal(a, 1)
		expect.equal(b, 0)
	end)

	t.test("claiming the same id calls nothing", function()
		local modals = ModalCoordinator.new()
		local a, b = 0, 0
		modals.claim("Team", function()
			a += 1
		end)
		modals.claim("Team", function()
			b += 1
		end)
		expect.equal(a, 0)
		expect.equal(b, 0)
		modals.closeAll()
		expect.equal(b, 1)
		expect.equal(a, 0)
	end)

	t.test("claim closes the base layer once", function()
		local modals = ModalCoordinator.new()
		local f = 0
		modals.setBase(function()
			f += 1
		end)
		modals.claim("LotManager", function() end)
		expect.equal(f, 1)
		modals.claim("Team", function() end)
		expect.equal(f, 1)
	end)

	t.test("finder opens over the base layer", function()
		local modals = ModalCoordinator.new()
		local f, g = 0, 0
		modals.setBase(function()
			f += 1
		end)
		modals.claim("Finder", function()
			g += 1
		end)
		expect.equal(f, 0)
		expect.equal(g, 0)
		modals.claim("Team", function() end)
		expect.equal(g, 1)
		expect.equal(f, 1)
	end)

	t.test("closeAll keeps the base layer", function()
		local modals = ModalCoordinator.new()
		local f, a = 0, 0
		modals.setBase(function()
			f += 1
		end)
		modals.claim("Finder", function()
			a += 1
		end)
		modals.closeAll()
		expect.equal(a, 1)
		expect.equal(f, 0)
		modals.claim("LotManager", function() end)
		expect.equal(f, 1)
	end)

	t.test("release forgets a holder", function()
		local modals = ModalCoordinator.new()
		local a = 0
		modals.claim("Team", function()
			a += 1
		end)
		modals.release("Team")
		modals.claim("LotManager", function() end)
		expect.equal(a, 0)
	end)

	t.test("setBase nil clears the base layer", function()
		local modals = ModalCoordinator.new()
		local f = 0
		modals.setBase(function()
			f += 1
		end)
		modals.setBase(nil)
		modals.claim("Team", function() end)
		expect.equal(f, 0)
	end)

	t.test("close callbacks may release and clear", function()
		local modals = ModalCoordinator.new()
		local f, b = 0, 0
		modals.setBase(function()
			f += 1
			modals.setBase(nil)
		end)
		modals.claim("Team", function()
			modals.release("Team")
		end)
		modals.claim("LotManager", function()
			b += 1
		end)
		expect.equal(f, 1)
		modals.closeAll()
		expect.equal(b, 1)
	end)

	t.test("OverBase holds Finder and JoinPad", function()
		expect.equal(ModalCoordinator.OverBase.Finder, true)
		expect.equal(ModalCoordinator.OverBase.JoinPad, true)
		expect.equal(ModalCoordinator.OverBase.LotManager, nil)
		expect.equal(ModalCoordinator.OverBase.Team, nil)
	end)

	-- CM2-49: the tutorial hint bar reads the held modal and the base layer.
	t.test("reports the held modal and the base layer", function()
		local modals = ModalCoordinator.new()
		expect.equal(modals.held(), nil)
		expect.falsy(modals.hasBase())
		modals.setBase(function() end)
		expect.truthy(modals.hasBase())
		modals.claim("Shop", function() end)
		expect.equal(modals.held(), "Shop")
		expect.falsy(modals.hasBase())
		modals.release("Shop")
		expect.equal(modals.held(), nil)
	end)

	-- CM2-G11: the quest panel re-checks its auto-open after every modal change.
	t.test("notifies listeners after every change", function()
		local modals = ModalCoordinator.new()
		local calls = 0
		local hasBase: boolean? = nil
		local heldId: string? = nil
		modals.onChange(function()
			calls += 1
			hasBase = modals.hasBase()
			heldId = modals.held()
		end)
		modals.setBase(function() end)
		expect.equal(calls, 1)
		expect.equal(hasBase, true)
		modals.claim("Team", function() end)
		expect.equal(calls, 2)
		expect.equal(hasBase, false)
		expect.equal(heldId, "Team")
		modals.release("Team")
		expect.equal(calls, 3)
		expect.equal(heldId, nil)
		modals.closeAll()
		expect.equal(calls, 4)
	end)

	t.test("a removed listener is not called", function()
		local modals = ModalCoordinator.new()
		local calls = 0
		local remove = modals.onChange(function()
			calls += 1
		end)
		remove()
		modals.setBase(nil)
		expect.equal(calls, 0)
	end)

	t.test("a failing listener does not stop the others", function()
		local modals = ModalCoordinator.new()
		local secondCalls = 0
		modals.onChange(function()
			error("listener boom")
		end)
		modals.onChange(function()
			secondCalls += 1
		end)
		expect.truthy(pcall(function()
			modals.claim("Team", function() end)
		end))
		expect.equal(secondCalls, 1)
	end)

	t.test("light panels keep the tiles (CM2-LAYOUT5)", function()
		local light = {
			"Quests",
			"Shop",
			"Decor",
			"DecorCrate",
			"Event",
			"Advent",
			"Music",
			"Radio",
			"Team",
			"LotManager",
		}
		local count = 0
		for _ in pairs(ModalCoordinator.Light) do
			count += 1
		end
		expect.equal(count, #light)
		for _, id in ipairs(light) do
			expect.equal(ModalCoordinator.Light[id], true)
		end
		for _, id in ipairs({
			"Layout",
			"Stocking",
			"DecorPlace",
			"BreakAreaMode",
			"JoinPad",
			"Finder",
			"Offer",
			"Community",
			"ReturnPanel",
		}) do
			expect.equal(ModalCoordinator.Light[id], nil)
		end
		expect.equal(ModalCoordinator.tilesShown(nil), true)
		expect.equal(ModalCoordinator.tilesShown("Quests"), true)
		expect.equal(ModalCoordinator.tilesShown("Stocking"), false)
		local modals = ModalCoordinator.new()
		local questsClosed = 0
		modals.claim("Quests", function()
			questsClosed += 1
		end)
		modals.claim("Layout", function() end)
		expect.equal(questsClosed, 1)
		expect.equal(modals.held(), "Layout")
	end)

	t.test("light panels keep the tiles through the HUD hide (CM2-LAYOUT5 A2)", function()
		local UiTheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UiTheme"))
		local visible = ModalCoordinator.actionTilesVisible
		local checked = 0
		for id in pairs(ModalCoordinator.Light) do
			if UiTheme.Dialogs[id] ~= nil then
				checked += 1
				expect.equal(UiTheme.hudHiddenBy(false, false, id), true)
				expect.equal(visible(false, id, false), true)
			end
		end
		expect.truthy(checked > 0)
		expect.equal(visible(false, "LotManager", false), true)
		expect.equal(visible(true, nil, false), false)
		expect.equal(visible(false, "Finder", false), false)
		expect.equal(visible(false, nil, true), false)
	end)

	t.test("outside tap action (CM2-LAYOUT5)", function()
		local action = ModalCoordinator.outsideAction
		expect.equal(action("Quests", false, false, 0, false), "closeModal")
		expect.equal(action("Quests", false, true, 0, false), "none")
		expect.equal(action("Quests", false, false, 12, false), "none")
		expect.equal(action("Quests", false, false, 0, true), "none")
		expect.equal(action("Quests", false, false, 11, false), "closeModal")
		expect.equal(action("Stocking", false, false, 0, false), "none")
		expect.equal(action(nil, true, false, 0, false), "closeComputer")
		expect.equal(action("Shop", true, false, 0, false), "closeComputer")
		expect.equal(action(nil, false, false, 0, false), "none")
	end)

	t.test("outside tap closes the offer popup (CM2-OFFERFIX)", function()
		local action = ModalCoordinator.outsideAction
		expect.equal(action("Offer", false, false, 0, false), "closeModal")
		expect.equal(action("Offer", false, false, 12, false), "none")
		expect.equal(ModalCoordinator.tilesShown("Offer"), false)
	end)

	t.test("prompts follow the holds (A3)", function()
		expect.equal(ModalCoordinator.promptsEnabled({}), true)
		expect.equal(ModalCoordinator.promptsEnabled({ Layout = true }), false)
		expect.equal(ModalCoordinator.promptsEnabled({ DecorPlace = true }), false)
		expect.equal(ModalCoordinator.promptsEnabled({ Layout = true, DecorPlace = true }), false)
	end)
end

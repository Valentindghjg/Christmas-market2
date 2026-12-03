--!strict
-- CM2-GOALPOP: the goal banner's shown-once timer and the Quests tile's unseen set (docs/plans/CM2-GOALPOP.md).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GoalPop = require(Shared:WaitForChild("GoalPop"))
	local expect = t.expect

	local function board(period: number, quests: { any }): any
		return { period = period, quests = quests }
	end

	t.test("new key pops once", function()
		local b = GoalPop.newBanner()
		expect.equal(GoalPop.setKey(b, "ladder:1", 6, false), true)
		expect.truthy(GoalPop.showing(b))
		expect.equal(GoalPop.setKey(b, "ladder:1", 6, false), false)
		expect.equal(GoalPop.setKey(b, "b", 6, false), true)
		expect.equal(GoalPop.setKey(b, "ladder:1", 6, false), false)
		expect.equal(GoalPop.showing(b), false)
	end)

	t.test("timer counts only while shown", function()
		local b = GoalPop.newBanner()
		GoalPop.setKey(b, "a", 6, false)
		GoalPop.tick(b, 4, false)
		expect.equal(b.remaining, 6)
		GoalPop.tick(b, 4, true)
		expect.truthy(GoalPop.showing(b))
		GoalPop.tick(b, 2.5, true)
		expect.equal(GoalPop.showing(b), false)
		expect.equal(b.remaining, 0)
	end)

	t.test("sticky collect stays", function()
		expect.equal(GoalPop.ladderKey({ step = 1, complete = false }), "ladder:1")
		expect.equal(GoalPop.ladderKey({ step = 1, complete = true }), "ladder:1:collect")
		local b = GoalPop.newBanner()
		GoalPop.setKey(b, "ladder:1:collect", 6, true)
		GoalPop.tick(b, 60, true)
		expect.truthy(GoalPop.showing(b))
		GoalPop.setKey(b, nil, 6, true)
		expect.equal(GoalPop.showing(b), false)
	end)

	t.test("replay re-arms", function()
		local b = GoalPop.newBanner()
		GoalPop.setKey(b, "a", 6, false)
		GoalPop.tick(b, 10, true)
		expect.equal(GoalPop.showing(b), false)
		GoalPop.replay(b, 6)
		expect.truthy(GoalPop.showing(b))
		local empty = GoalPop.newBanner()
		GoalPop.replay(empty, 6)
		expect.equal(GoalPop.showing(empty), false)
	end)

	t.test("seen set", function()
		local seen = GoalPop.newSeen()
		local rows = {
			{ slot = 1 },
			{ slot = 2, claimed = true },
			{ slot = 3 },
			{ slot = 4, locked = true },
		}
		local current = board(3, rows)
		local ids = GoalPop.activeIds(current)
		expect.equal(#ids, 2)
		expect.equal(ids[1], "3:1")
		expect.equal(ids[2], "3:3")
		expect.equal(GoalPop.unseenCount(seen, current), 2)
		GoalPop.markSeen(seen, current)
		expect.equal(GoalPop.unseenCount(seen, current), 0)
		expect.equal(GoalPop.unseenCount(seen, board(4, rows)), 2)
	end)

	t.test("bonus unlock is new", function()
		local seen = GoalPop.newSeen()
		local locked = board(3, { { slot = 1 }, { slot = 4, locked = true } })
		GoalPop.markSeen(seen, locked)
		expect.equal(GoalPop.unseenCount(seen, locked), 0)
		local unlocked = board(3, { { slot = 1 }, { slot = 4, locked = false } })
		expect.equal(GoalPop.unseenCount(seen, unlocked), 1)
	end)

	t.test("malformed board", function()
		local seen = GoalPop.newSeen()
		for _, bad in ipairs({ {}, { quests = "x" } }) do
			expect.equal(#GoalPop.activeIds(bad), 0)
			expect.equal(GoalPop.unseenCount(seen, bad), 0)
		end
		expect.equal(#GoalPop.activeIds(nil), 0)
		expect.equal(GoalPop.unseenCount(seen, nil), 0)
	end)
end

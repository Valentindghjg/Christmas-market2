--!strict
-- CM2-VIP: the VIP guest schedule and the paid VIPs, headless with fake companies, NPCs and clock.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local VipGuestService = require(Services:WaitForChild("VipGuestService"))
	local expect = t.expect

	local A = "save:a"
	local Vip = GameConfig.VipGuest

	local function harness()
		local h: any = {
			now = 0,
			ready = true,
			status = { pending = 0, tutorialDone = false },
			visits = {},
			spawns = {},
			pays = {},
			notices = {},
			refuse = false,
			seq = 0,
		}
		h.companies = {
			liveCompanyIds = function()
				return { A }
			end,
			vipStatus = function(_, companyId)
				return if companyId == A then table.clone(h.status) else nil
			end,
		}
		h.npc = {
			spawnVip = function(_, companyId, plotId, paid)
				table.insert(h.spawns, { companyId = companyId, plotId = plotId, paid = paid, at = h.now })
				if h.refuse then
					return false, "NoRoom"
				end
				h.seq += 1
				local visitId = "visit:" .. h.seq
				h.visits[visitId] = {
					state = if paid then "Browsing" else "VipWaiting",
					vip = if paid then "Paid" else "Offer",
					sold = false,
				}
				return true, visitId
			end,
			payVip = function(_, visitId)
				table.insert(h.pays, visitId)
				local visit = h.visits[visitId]
				if visit == nil or visit.vip ~= "Offer" then
					return false
				end
				visit.vip = "Paid"
				return true
			end,
			vipVisit = function(_, visitId)
				local visit = h.visits[visitId]
				return if visit then table.clone(visit) else nil
			end,
		}
		h.service = VipGuestService.new({
			companies = h.companies,
			npc = h.npc,
			plotOf = function()
				return "Plot_01"
			end,
			clock = function()
				return h.now
			end,
			productReady = function()
				return h.ready
			end,
			notify = function(companyId, key)
				table.insert(h.notices, { companyId = companyId, key = key })
			end,
		})
		return h
	end

	-- Ticks once per second for `seconds`.
	local function run(h, seconds: number)
		for _ = 1, seconds do
			h.now += 1
			h.service:tick()
		end
	end

	t.test("the first offer comes 20 s after the tutorial, then every 600 s", function()
		local h = harness()
		run(h, 100)
		expect.equal(#h.spawns, 0)
		h.status.tutorialDone = true
		h.ready = false
		run(h, 100)
		expect.equal(#h.spawns, 0)
		h.ready = true
		run(h, 1) -- the first pass that sees the tutorial Done
		local doneAt = h.now
		run(h, Vip.FirstDelaySeconds - 1)
		expect.equal(#h.spawns, 0)
		run(h, 1)
		expect.equal(#h.spawns, 1)
		expect.equal(h.spawns[1].at - doneAt, Vip.FirstDelaySeconds)
		expect.equal(h.spawns[1].paid, false)
		expect.equal(h.notices[1].key, "vipArrived")
		expect.truthy(h.service:promptable(A))
		-- He leaves unpaid: no new offer before the interval.
		h.visits["visit:1"] = nil
		run(h, Vip.IntervalSeconds - 1)
		expect.equal(#h.spawns, 1)
		run(h, 1)
		expect.equal(#h.spawns, 2)
		expect.equal(h.spawns[2].at - h.spawns[1].at, Vip.IntervalSeconds)
		expect.equal(#h.pays, 0)
	end)

	t.test("paying turns the waiting VIP into a paid one", function()
		local h = harness()
		h.status.tutorialDone = true
		run(h, Vip.FirstDelaySeconds + 1)
		expect.equal(#h.spawns, 1)
		expect.truthy(h.service:promptable(A))
		h.status.pending = 1
		expect.falsy(h.service:promptable(A))
		h.service:wake(A)
		expect.equal(#h.pays, 1)
		expect.equal(h.pays[1], "visit:1")
		expect.equal(h.visits["visit:1"].vip, "Paid")
		run(h, 5)
		expect.equal(#h.pays, 1)
		expect.equal(#h.spawns, 1)
		-- He bought: the pending VIP is used and the slot clears.
		h.visits["visit:1"].sold = true
		h.status.pending = 0
		run(h, 1)
		expect.equal(h.service:stateForTest(A).active, nil)
	end)

	t.test("a late receipt still brings a paid VIP", function()
		local h = harness()
		h.status.tutorialDone = true
		h.status.pending = 1
		h.refuse = true
		h.service:wake(A)
		expect.equal(#h.spawns, 1)
		expect.equal(h.spawns[1].paid, true)
		run(h, Vip.PaidRetrySeconds - 1)
		expect.equal(#h.spawns, 1)
		run(h, 1)
		expect.equal(#h.spawns, 2)
		expect.equal(h.spawns[2].paid, true)
		h.refuse = false
		run(h, Vip.PaidRetrySeconds)
		expect.equal(#h.spawns, 3)
		expect.equal(h.service:stateForTest(A).active.kind, "Paid")
		-- No offer while a paid VIP is pending.
		for _, spawn in ipairs(h.spawns) do
			expect.equal(spawn.paid, true)
		end
		expect.equal(#h.notices, 0)
	end)

	t.test("offers stay off while setOffersForTest(false)", function()
		local h = harness()
		h.status.tutorialDone = true
		h.ready = true
		h.service:setOffersForTest(false)
		run(h, Vip.FirstDelaySeconds + Vip.IntervalSeconds + 10)
		expect.equal(#h.spawns, 0)
		expect.equal(#h.notices, 0)
		h.service:setOffersForTest(true)
		run(h, Vip.FirstDelaySeconds) -- the first pass sets nextOfferAt
		expect.equal(#h.spawns, 0)
		run(h, 1)
		expect.equal(#h.spawns, 1)
		expect.equal(h.spawns[1].paid, false)
	end)

	t.test("a pending VIP is served while offers are off", function()
		local h = harness()
		h.status.tutorialDone = true
		h.service:setOffersForTest(false)
		h.status.pending = 1
		run(h, 1)
		expect.equal(#h.spawns, 1)
		expect.equal(h.spawns[1].paid, true)
		expect.equal(h.service:stateForTest(A).active.kind, "Paid")
	end)
end

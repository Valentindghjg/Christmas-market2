--!strict
-- CM2-SHOPAPPEAL-b: this session's sales numbers per live save (read only, fake clock and probe).
return function(t)
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local SessionStatsService = require(Services:WaitForChild("SessionStatsService"))
	local expect = t.expect

	local A = "save:a"
	local B = "save:b"

	local function setup()
		local env: any = {
			now = 0,
			live = { A },
			revenue = { [A] = 0, [B] = 0 },
			waits = { [A] = {}, [B] = {} },
			fail = {},
		}
		env.service = SessionStatsService.new({
			clock = function()
				return env.now
			end,
			liveCompanyIds = function()
				return env.live
			end,
			probe = function(companyId: string)
				if env.fail[companyId] then
					error("probe down")
				end
				return { revenue = env.revenue[companyId], waits = table.clone(env.waits[companyId]) }
			end,
		})
		return env
	end

	t.test("baseline: the first poll counts nothing", function()
		local env = setup()
		env.revenue[A] = 5000
		expect.equal(env.service:statsOf(A), nil)
		env.service:poll()
		local stats = env.service:statsOf(A)
		expect.equal(stats.sessionSeconds, 0)
		expect.equal(stats.windowSeconds, 0)
		expect.equal(stats.windowCash, 0)
		expect.equal(stats.sessionCash, 0)
		expect.equal(stats.waitSeconds, 0)
	end)

	t.test("window: only the last windowSeconds of sales", function()
		local env = setup()
		env.service:poll()
		env.now = 10
		env.revenue[A] = 300
		env.service:poll()
		env.now = 400
		env.revenue[A] = 500
		env.service:poll()
		local early = env.service:statsOf(A)
		expect.equal(early.windowCash, 500)
		expect.equal(early.windowSeconds, 400)
		env.now = 700
		env.service:poll()
		local stats = env.service:statsOf(A)
		expect.equal(stats.windowCash, 200)
		expect.equal(stats.windowSeconds, 600)
		expect.equal(stats.sessionSeconds, 700)
		expect.equal(stats.sessionCash, 500)
	end)

	t.test("drop: a lower revenue only rebases", function()
		local env = setup()
		env.revenue[A] = 800
		env.service:poll()
		env.now = 10
		env.revenue[A] = 100
		env.service:poll()
		expect.equal(env.service:statsOf(A).sessionCash, 0)
		env.now = 20
		env.revenue[A] = 150
		env.service:poll()
		local stats = env.service:statsOf(A)
		expect.equal(stats.sessionCash, 50)
		expect.equal(stats.windowCash, 50)
	end)

	t.test("waits: one per requestId, first sight uncounted", function()
		local env = setup()
		env.waits[A] = { old = 90 }
		env.service:poll()
		env.now = 10
		env.waits[A] = { old = 90, r1 = 120 }
		env.service:poll()
		expect.equal(env.service:statsOf(A).waitSeconds, 120)
		env.now = 20
		env.service:poll() -- r1 still pending: not counted again
		expect.equal(env.service:statsOf(A).waitSeconds, 120)
		env.now = 30
		env.waits[A] = { r2 = 60 }
		env.service:poll() -- r1 and old delivered, r2 new
		expect.equal(env.service:statsOf(A).waitSeconds, 180)
		env.now = 40
		env.waits[A] = { r2 = 60, bad = -5 }
		env.service:poll() -- an invalid wait counts 0
		expect.equal(env.service:statsOf(A).waitSeconds, 180)
	end)

	t.test("errors: non-live saves drop, a failing probe skips one save", function()
		local env = setup()
		env.live = { A, B }
		env.service:poll()
		env.now = 10
		env.revenue[A] = 100
		env.revenue[B] = 70
		env.fail[A] = true
		env.service:poll()
		expect.equal(env.service:statsOf(A).sessionCash, 0)
		expect.equal(env.service:statsOf(B).sessionCash, 70)
		env.fail[A] = nil
		env.now = 20
		env.service:poll()
		expect.equal(env.service:statsOf(A).sessionCash, 100)
		env.live = { B }
		env.service:poll()
		expect.equal(env.service:statsOf(A), nil)
		expect.equal(env.service:statsOf(nil), nil)
		expect.truthy(env.service:statsOf(B) ~= nil)
	end)
end

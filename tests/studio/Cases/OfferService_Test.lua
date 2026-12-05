--!strict
-- CM2-SHOPAPPEAL-a: the offer server (moments, budget, Shop.OfferAsk / Shop.OfferAnswer, analytics) over fake deps.
return function(t)
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local OfferService = require(Services:WaitForChild("OfferService"))
	local expect = t.expect

	local USER = 42
	local OTHER = 43
	local COMPANY = "save:42_0a0a0a0a0a0a0a0a"

	local function setup()
		local env: any = {
			now = 10000,
			active = { [USER] = COMPANY },
			hq = { [COMPANY] = 1 },
			offerable = {} :: { [string]: boolean },
			queue = {} :: { [string]: number },
			tired = {} :: { [string]: number },
			players = { [COMPANY] = { USER } },
			pushes = {},
			logs = {},
		}
		env.service = OfferService.new({
			clock = function()
				return env.now
			end,
			monetization = {
				offerable = function(_self, _userId, key)
					return env.offerable[key] == true
				end,
			},
			activeCompanyId = function(userId)
				return env.active[userId]
			end,
			hqLevelOf = function(companyId)
				return env.hq[companyId]
			end,
			playersOn = function(companyId)
				return env.players[companyId] or {}
			end,
			liveCompanyIds = function()
				return { COMPANY }
			end,
			queueLength = function(companyId)
				return env.queue[companyId] or 0
			end,
			tiredCount = function(companyId)
				return env.tired[companyId] or 0
			end,
			push = function(userId, trigger)
				table.insert(env.pushes, userId .. ":" .. trigger)
			end,
			log = function(userId, eventName, trigger, productKey)
				table.insert(env.logs, { userId = userId, event = eventName, trigger = trigger, key = productKey })
			end,
		})
		return env
	end

	local count = 0
	local function request(env, userId: number, action: string, payload: any)
		count += 1
		return env.service:handle(userId, {
			version = 1,
			requestId = string.format("offer_%06d", count),
			action = action,
			payload = payload,
		})
	end

	local function ask(env, trigger: string, userId: number?)
		return request(env, userId or USER, "Shop.OfferAsk", { trigger = trigger })
	end

	t.test("push once", function()
		local env = setup()
		env.service:moment(USER, "Tired")
		env.now += 1
		env.service:moment(USER, "Tired")
		expect.equal(#env.pushes, 1)
		expect.equal(env.pushes[1], USER .. ":Tired")
		-- After 31 s the moment lapsed and is pushed again.
		env.now += 31
		env.service:moment(USER, "Tired")
		expect.equal(#env.pushes, 2)
	end)

	t.test("ask", function()
		local env = setup()
		env.offerable.BoostRested = true
		env.offerable.CashCabin = true
		env.offerable.CashPinecone = true
		-- No server moment yet.
		expect.equal(ask(env, "Tired").errorCode, "OfferNoMoment")
		env.service:moment(USER, "Tired")
		local response = ask(env, "Tired")
		expect.truthy(response.ok)
		expect.equal(response.data.trigger, "Tired")
		expect.equal(response.data.productKey, "BoostRested")
		expect.equal(#env.logs, 1)
		expect.equal(env.logs[1].event, "OfferShown")
		expect.equal(env.logs[1].trigger, "Tired")
		expect.equal(env.logs[1].key, "BoostRested")
		-- Shown: the budget holds the next moment back.
		env.service:moment(USER, "Shortfall")
		expect.equal(ask(env, "Shortfall").errorCode, "OfferBudget")
		-- Amendment 1: HQ 3 offers CashCabin once the budget allows.
		env.now += 240
		env.hq[COMPANY] = 3
		env.service:moment(USER, "Shortfall")
		local shortfall = ask(env, "Shortfall")
		expect.truthy(shortfall.ok)
		expect.equal(shortfall.data.productKey, "CashCabin")
		-- No HQ level known: level 1.
		env.now += 240
		env.hq[COMPANY] = nil
		env.service:moment(USER, "Shortfall")
		expect.equal(ask(env, "Shortfall").data.productKey, "CashPinecone")
	end)

	t.test("ineligible", function()
		local env = setup()
		env.service:moment(USER, "Busy")
		local response = ask(env, "Busy")
		expect.equal(response.errorCode, "OfferNone")
		expect.equal(#env.logs, 0)
		-- The moment is cleared and nothing was spent from the budget.
		expect.equal(ask(env, "Busy").errorCode, "OfferNoMoment")
		env.offerable.CashPinecone = true
		expect.truthy(ask(env, "Rotation").ok)
	end)

	t.test("answer", function()
		local env = setup()
		local tapped = request(env, USER, "Shop.OfferAnswer", { trigger = "Rotation", answer = "Tapped" })
		expect.truthy(tapped.ok)
		expect.equal(env.logs[1].event, "OfferTapped")
		expect.equal(env.logs[1].trigger, "Rotation")
		local muted = request(env, USER, "Shop.OfferAnswer", { trigger = "Busy", answer = "NotNow" })
		expect.truthy(muted.ok)
		expect.equal(env.logs[2].event, "OfferMuted")
		expect.equal(env.logs[2].trigger, "Busy")
		env.service:moment(USER, "Busy")
		expect.equal(#env.pushes, 0)
		env.offerable.BoostCashX2 = true
		expect.equal(ask(env, "Busy").errorCode, "OfferMuted")
	end)

	t.test("tick", function()
		local env = setup()
		env.queue[COMPANY] = 5
		env.service:tick()
		expect.equal(#env.pushes, 0)
		env.queue[COMPANY] = 6
		env.service:tick()
		expect.equal(#env.pushes, 1)
		expect.equal(env.pushes[1], USER .. ":Busy")
		env.queue[COMPANY] = 0
		env.tired[COMPANY] = 1
		env.service:tick()
		expect.equal(#env.pushes, 2)
		expect.equal(env.pushes[2], USER .. ":Tired")
		-- A purchase holds every offer back for 60 s.
		env.offerable.BoostRested = true
		env.service:notePurchase(USER)
		expect.equal(ask(env, "Tired").errorCode, "OfferAfterPurchase")
		env.service:forgetUser(USER)
		expect.equal(ask(env, "Tired").errorCode, "OfferNoMoment")
	end)

	t.test("guards", function()
		local env = setup()
		expect.equal(ask(env, "Grant").errorCode, "InvalidTrigger")
		expect.equal(
			request(env, USER, "Shop.OfferAnswer", { trigger = "Busy", answer = "Yes" }).errorCode,
			"InvalidAnswer"
		)
		expect.equal(
			request(env, USER, "Shop.OfferAsk", { trigger = "Busy", productKey = "CashMountain" }).errorCode,
			"UnexpectedField"
		)
		expect.equal(request(env, USER, "Shop.Catalog", {}).errorCode, "UnknownAction")
		expect.equal(ask(env, "Rotation", OTHER).errorCode, "NoActiveSave")
		-- 6 requests per 10 s per player: the call above and 5 more pass, the 7th is RateLimited.
		for _ = 1, 5 do
			expect.truthy(ask(env, "Rotation", OTHER).errorCode ~= "RateLimited")
		end
		expect.equal(ask(env, "Rotation", OTHER).errorCode, "RateLimited")
		env.now += 11
		expect.equal(ask(env, "Rotation", OTHER).errorCode, "NoActiveSave")
	end)
end

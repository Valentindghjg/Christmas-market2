--!strict
-- CM2-SHOPAPPEAL-c: the server-wide purchase toast queue: one broadcast per gap, capped, aged out; the buyer's
-- celebration at once; the payload carries only the display name and the product key.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local SocialToastService = require(Services:WaitForChild("SocialToastService"))
	local expect = t.expect

	local BUYER = 42
	local START = 1000

	local function setup()
		local env: any = {
			now = START,
			names = { [BUYER] = "Ava" },
			broadcasts = {},
			celebrations = {},
		}
		env.toasts = SocialToastService.new({
			clock = function()
				return env.now
			end,
			displayName = function(userId: number)
				return env.names[userId]
			end,
			broadcast = function(payload)
				table.insert(env.broadcasts, payload)
			end,
			celebrate = function(userId: number, payload)
				table.insert(env.celebrations, { userId = userId, payload = payload })
			end,
		})
		return env
	end

	local function product(key: string): ShopConfig.Product
		return assert(ShopConfig.byKey(key), key)
	end

	local function keyCount(value: { [string]: any }): number
		local count = 0
		for _ in pairs(value) do
			count += 1
		end
		return count
	end

	t.test("one grant", function()
		local env = setup()
		expect.equal(env.toasts:announce(BUYER, product("DecorVillageExpress")), "Queued")
		expect.equal(#env.broadcasts, 1)
		local toast = env.broadcasts[1]
		expect.equal(keyCount(toast), 3)
		expect.equal(toast.kind, "Toast")
		expect.equal(toast.name, "Ava")
		expect.equal(toast.productKey, "DecorVillageExpress")
		expect.equal(#env.celebrations, 1)
		expect.equal(env.celebrations[1].userId, BUYER)
		local celebrate = env.celebrations[1].payload
		expect.equal(keyCount(celebrate), 2)
		expect.equal(celebrate.kind, "Celebrate")
		expect.equal(celebrate.productKey, "DecorVillageExpress")
		local state = env.toasts:stateForTest()
		expect.equal(state.announced, 1)
		expect.equal(state.celebrated, 1)
		expect.equal(state.queued, 0)
	end)

	t.test("two at once", function()
		local env = setup()
		expect.equal(env.toasts:announce(BUYER, product("DecorVillageExpress")), "Queued")
		expect.equal(env.toasts:announce(BUYER, product("TreeFrostcrown")), "Queued")
		expect.equal(#env.broadcasts, 1)
		expect.equal(#env.celebrations, 2)
		env.now = START + 19
		env.toasts:tick()
		expect.equal(#env.broadcasts, 1)
		env.now = START + 20
		env.toasts:tick()
		expect.equal(#env.broadcasts, 2)
		expect.equal(env.broadcasts[2].productKey, "TreeFrostcrown")
		env.now = START + 60
		env.toasts:tick()
		env.toasts:tick()
		expect.equal(#env.broadcasts, 2)
	end)

	t.test("not toastable", function()
		local env = setup()
		for _, key in ipairs({ "CashPinecone", "StarterPack", "BoostRested", "VipGuest" }) do
			expect.equal(env.toasts:announce(BUYER, product(key)), "NotToasted")
		end
		expect.equal(#env.broadcasts, 0)
		expect.equal(#env.celebrations, 0)
		expect.equal(env.toasts:stateForTest().queued, 0)
	end)

	t.test("cap and age", function()
		local env = setup()
		-- A toast went out just before, so the gap holds the next ones in the queue.
		env.now = START - 5
		expect.equal(env.toasts:announce(BUYER, product("DecorToyTrain")), "Queued")
		expect.equal(#env.broadcasts, 1)
		-- Six announces at t: five fill the queue, the sixth finds it full (no enqueue).
		env.now = START
		for _ = 1, 5 do
			expect.equal(env.toasts:announce(BUYER, product("DecorToyTrain")), "Queued")
		end
		expect.equal(env.toasts:announce(BUYER, product("DecorToyTrain")), "QueueFull")
		local state = env.toasts:stateForTest()
		expect.equal(state.queued, ShopConfig.SocialToast.queueMax)
		expect.equal(state.celebrated, 7)
		expect.equal(#env.broadcasts, 1)
		-- Entries older than maxAgeSeconds are dropped unsent.
		env.now = START + ShopConfig.SocialToast.maxAgeSeconds + 1
		env.toasts:tick()
		expect.equal(env.toasts:stateForTest().queued, 0)
		expect.equal(#env.broadcasts, 1)
	end)

	t.test("name rules", function()
		local env = setup()
		env.names[BUYER] = nil
		expect.equal(env.toasts:announce(BUYER, product("DecorToyTrain")), "NoName")
		expect.equal(#env.broadcasts, 0)
		expect.equal(#env.celebrations, 0)
		env.names[BUYER] = string.rep("a", 40)
		expect.equal(env.toasts:announce(BUYER, product("DecorToyTrain")), "Queued")
		expect.equal(#env.broadcasts[1].name, 32)
	end)
end

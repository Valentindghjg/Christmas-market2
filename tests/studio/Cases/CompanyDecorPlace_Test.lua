--!strict
-- CM2-DECO3: Decor.Place and Decor.PickUp through CompanyStateService:handle (gate, replay, exact
-- payload, members, rate limit), the decor handler, a reload and the crate view.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local DecorFootprint = require(Shared:WaitForChild("DecorFootprint"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Service = require(Services:WaitForChild("CompanyStateService"))
	local expect = t.expect

	local COMPANY = "personal:42"
	local GIFT = "MarketGiftPile"
	local SNOWMAN = "AdventSnowman"
	local IGLOO = "FrostIgloo"

	local function deepCopy(value: any): any
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = deepCopy(inner)
		end
		return copy
	end

	local function deepEqual(a: any, b: any): boolean
		if type(a) ~= "table" or type(b) ~= "table" then
			return a == b
		end
		for key, value in pairs(a) do
			if not deepEqual(value, b[key]) then
				return false
			end
		end
		for key in pairs(b) do
			if a[key] == nil then
				return false
			end
		end
		return true
	end

	-- Stores detached copies, so a reload reads only what was saved.
	local function fakePersistence()
		local records = {}
		return {
			load = function(_, companyId, ownerUserId)
				local stored = records[companyId]
				if stored == nil then
					return BusinessState.new(companyId, ownerUserId), nil
				end
				return BusinessState.migrate(deepCopy(stored), companyId, ownerUserId)
			end,
			save = function(_, companyId, state)
				records[companyId] = deepCopy(state)
				return true, nil
			end,
			release = function()
				return true, nil
			end,
		}
	end

	local function setup()
		local service = Service.new(fakePersistence(), function()
			return 1000
		end, function()
			return 0.5
		end, function() end)
		local state = service:loadCompany(COMPANY, 42)
		return service, state
	end

	local sequence = 0
	local function send(service, userId: number, action: string, payload, requestId: string?)
		sequence += 1
		return service:handle(COMPANY, userId, {
			version = 1,
			requestId = requestId or string.format("deco3_%04d", sequence),
			action = action,
			payload = payload,
		})
	end

	local function place(service, userId: number, payload, requestId: string?)
		return send(service, userId, "Decor.Place", payload, requestId)
	end

	local function crateView(service)
		local response = send(service, 42, "Company.GetSummary", {})
		expect.truthy(response.ok)
		return response.data.decorCrate
	end

	local function gift(x: number, z: number)
		return { itemId = GIFT, x = x, z = z, yaw = 0 }
	end

	t.test("place and pick up via handle", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 1
		local calls, last = 0, nil
		service:setDecorChangedHandler(function(companyId: string, placements)
			expect.equal(companyId, COMPANY)
			calls += 1
			last = placements
		end)
		local revision = state.revision
		local placed = place(service, 42, gift(-30, 0), "deco3_place_0001")
		expect.truthy(placed.ok)
		expect.equal(state.revision, revision + 1)
		expect.equal(placed.data.placementId, "decor:deco3_place_0001")
		expect.equal(placed.decorChanged, nil)
		expect.equal(calls, 1)
		expect.equal(#last, 1)
		expect.equal(last[1].itemId, GIFT)
		expect.truthy(last[1] ~= state.decorPlacements[1])
		expect.equal(state.decorInventory[GIFT], nil)
		local picked = send(service, 42, "Decor.PickUp", { placementId = "decor:deco3_place_0001" })
		expect.truthy(picked.ok)
		expect.equal(state.revision, revision + 2)
		expect.equal(calls, 2)
		expect.equal(#last, 0)
		expect.equal(state.decorInventory[GIFT], 1)
	end)

	t.test("replay is not a second move", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 2
		expect.truthy(place(service, 42, gift(-30, 0), "deco3_replay_01").ok)
		local replay = place(service, 42, gift(-30, 6), "deco3_replay_01")
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(#state.decorPlacements, 1)
		expect.equal(state.decorInventory[GIFT], 1)
	end)

	t.test("payload is exact", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 1
		local before = deepCopy(state.decorInventory)
		expect.equal(
			place(service, 42, { itemId = GIFT, x = -30, z = 0, yaw = 0, count = 1 }).errorCode,
			"UnexpectedField"
		)
		expect.equal(place(service, 42, { itemId = GIFT, x = -30, z = 0 }).errorCode, "UnexpectedField")
		expect.equal(place(service, 42, { itemId = GIFT, x = -30, z = 0, yaw = 30 }).errorCode, "InvalidPlacement")
		expect.equal(place(service, 42, gift(0.3, 0)).errorCode, "InvalidPlacement")
		expect.equal(place(service, 42, gift(0 / 0, 0)).errorCode, "InvalidPlacement")
		expect.equal(place(service, 42, gift(-30, 500)).errorCode, "InvalidPlacement")
		expect.equal(place(service, 42, { itemId = "Nope", x = -30, z = 0, yaw = 0 }).errorCode, "UnknownItem")
		expect.equal(send(service, 42, "Decor.PickUp", { placementId = 5 }).errorCode, "InvalidPlacementId")
		expect.equal(send(service, 42, "Decor.PickUp", { placementId = "" }).errorCode, "InvalidPlacementId")
		expect.equal(
			send(service, 42, "Decor.PickUp", { placementId = "decor:x", itemId = GIFT }).errorCode,
			"UnexpectedField"
		)
		expect.equal(#state.decorPlacements, 0)
		expect.truthy(deepEqual(state.decorInventory, before))
	end)

	t.test("members only, rate limited", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 1
		state.members["77"] = "Member"
		expect.equal(place(service, 99, gift(-30, 0)).errorCode, "Forbidden")
		expect.equal(#state.decorPlacements, 0)
		expect.truthy(place(service, 77, gift(-30, 0)).ok)
		for _ = 2, 10 do
			expect.equal(place(service, 77, gift(-30, 6)).errorCode, "NotInCrate")
		end
		state.decorInventory[GIFT] = 1
		expect.equal(place(service, 77, gift(-30, 6)).errorCode, "RateLimited")
		expect.equal(#state.decorPlacements, 1)
		expect.equal(state.decorInventory[GIFT], 1)
	end)

	t.test("closed gate places nothing", function()
		local service, state = setup()
		service:setDecorGateForTest(false) -- Amendment 1: in Studio nil means open
		state.decorInventory[GIFT] = 1
		local response = place(service, 42, gift(-30, 0))
		expect.falsy(response.ok)
		expect.equal(response.errorCode, "UnknownItem")
		expect.equal(#state.decorPlacements, 0)
		expect.equal(state.decorInventory[GIFT], 1)
		expect.equal(#crateView(service).items, 0)
	end)

	t.test("reload keeps placements", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 1
		state.decorInventory[SNOWMAN] = 1
		expect.truthy(place(service, 42, gift(-30, 0)).ok)
		expect.truthy(place(service, 42, { itemId = SNOWMAN, x = -30, z = 6, yaw = 45 }).ok)
		local saved = deepCopy(state.decorPlacements)
		expect.truthy(service:unloadCompany(COMPANY))
		local reloaded = service:loadCompany(COMPANY, 42)
		expect.truthy(reloaded)
		expect.truthy(deepEqual(reloaded.decorPlacements, saved))
		expect.equal(reloaded.decorInventory[GIFT], nil)
		expect.equal(reloaded.decorInventory[SNOWMAN], nil)
	end)

	-- CM2-32/33a: Decor.Move via handle.
	local function move(
		service,
		userId: number,
		placementId: string,
		x: number,
		z: number,
		yaw: number,
		requestId: string?
	)
		return send(service, userId, "Decor.Move", { placementId = placementId, x = x, z = z, yaw = yaw }, requestId)
	end

	t.test("move via handle", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 2
		expect.truthy(place(service, 42, gift(-30, 0), "move_place_0001").ok)
		local calls, last = 0, nil
		service:setDecorChangedHandler(function(_companyId: string, placements)
			calls += 1
			last = placements
		end)
		local revision = state.revision
		local moved = move(service, 42, "decor:move_place_0001", -30, 6, 90)
		expect.truthy(moved.ok)
		expect.equal(state.revision, revision + 1)
		expect.equal(moved.decorChanged, nil)
		expect.equal(calls, 1)
		expect.equal(#last, 1)
		expect.equal(last[1].id, "decor:move_place_0001")
		expect.equal(last[1].x, -30)
		expect.equal(last[1].z, 6)
		expect.equal(last[1].yaw, 90)
		expect.equal(state.decorInventory[GIFT], 1)
	end)

	t.test("move replay moves once", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 1
		expect.truthy(place(service, 42, gift(-30, 0), "move_replay_0001").ok)
		local id = "decor:move_replay_0001"
		expect.truthy(move(service, 42, id, -30, 6, 0, "move_replay_req1").ok)
		local replay = move(service, 42, id, -30, 0, 0, "move_replay_req1")
		expect.falsy(replay.ok)
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(replay.previousResult, "Success")
		expect.equal(state.decorPlacements[1].z, 6)
		service:setDecorGateForTest(false)
		expect.truthy(move(service, 42, id, -30, 0, 0).ok)
		expect.equal(state.decorPlacements[1].z, 0)
	end)

	t.test("move members only, rate limited", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[GIFT] = 1
		state.members["77"] = "Member"
		expect.truthy(place(service, 42, gift(-30, 0), "move_member_0001").ok)
		local id = "decor:move_member_0001"
		local before = deepCopy(state.decorPlacements)
		expect.equal(move(service, 99, id, -30, 6, 0).errorCode, "Forbidden")
		expect.truthy(deepEqual(state.decorPlacements, before))
		for index = 1, 10 do
			local z = if index % 2 == 1 then 6 else 0
			expect.truthy(move(service, 77, id, -30, z, 0).ok)
		end
		expect.equal(move(service, 77, id, -30, 6, 0).errorCode, "RateLimited")
		expect.equal(state.decorPlacements[1].z, 0)
	end)

	t.test("crate view", function()
		local service, state = setup()
		service:setDecorGateForTest(true)
		state.decorInventory[IGLOO] = 3
		state.decorInventory[SNOWMAN] = 2
		state.decorInventory[GIFT] = 1
		expect.truthy(place(service, 42, gift(-30, 0)).ok)
		local view = crateView(service)
		expect.equal(view.placed, 1)
		expect.equal(view.max, GameConfig.DecorPlacement.MaxPlaced)
		expect.equal(view.max, 40)
		expect.equal(#view.items, 2)
		local ids = DecorFootprint.ids()
		expect.equal(view.items[1].id, SNOWMAN)
		expect.equal(view.items[1].count, 2)
		expect.equal(view.items[2].id, IGLOO)
		expect.equal(view.items[2].count, 3)
		local snowmanAt, iglooAt = table.find(ids, SNOWMAN), table.find(ids, IGLOO)
		expect.truthy(snowmanAt ~= nil and iglooAt ~= nil and snowmanAt < iglooAt)
	end)
end

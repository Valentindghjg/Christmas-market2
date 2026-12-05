--!strict
-- CM2-32/33b: Hq.Move through CompanyStateService:handle (members, replay, rate limit, the busy
-- guard and the moved handler).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local Service = require(Services:WaitForChild("CompanyStateService"))
	local expect = t.expect

	local COMPANY = "personal:42"
	local V0 = { x = -8, z = -12, yaw = 0 }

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

	local function fakePersistence()
		return {
			load = function(_, companyId, ownerUserId)
				return BusinessState.new(companyId, ownerUserId), nil
			end,
			save = function()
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
	local function moveHq(service, userId: number, spot, requestId: string?)
		sequence += 1
		return service:handle(COMPANY, userId, {
			version = 1,
			requestId = requestId or string.format("hqmove_%04d", sequence),
			action = "Hq.Move",
			payload = { x = spot.x, z = spot.z, yaw = spot.yaw },
		})
	end

	t.test("handle", function()
		local service, state = setup()
		state.members["77"] = "Member"
		local calls, lastHq, lastLevel = 0, nil, nil
		service:setHqMovedHandler(function(companyId: string, hq, hqLevel: number)
			expect.equal(companyId, COMPANY)
			calls += 1
			lastHq = hq
			lastLevel = hqLevel
		end)
		-- A member moves it; revision +1, the handler runs once with the new frame.
		local revision = state.revision
		local moved = moveHq(service, 77, V0, "hqmove_member_0001")
		expect.truthy(moved.ok)
		expect.equal(state.revision, revision + 1)
		expect.equal(moved.data.z, V0.z)
		expect.equal(moved.hqMoved, nil)
		expect.equal(state.hqPlacement.z, V0.z)
		expect.equal(calls, 1)
		expect.equal(lastHq.z, V0.z)
		expect.equal(lastLevel, 1)
		expect.equal(service:npcHqPlacement(COMPANY).z, V0.z)
		expect.equal(service:npcHqPlacement("personal:none"), nil)
		-- The replay changes nothing and runs no handler.
		local replay = moveHq(service, 77, { x = -8, z = -4, yaw = 0 }, "hqmove_member_0001")
		expect.equal(replay.errorCode, "DuplicateRequest")
		expect.equal(state.hqPlacement.z, V0.z)
		expect.equal(calls, 1)
		-- Not a member.
		local before = deepCopy(state.hqPlacement)
		expect.equal(moveHq(service, 99, { x = -8, z = -4, yaw = 0 }).errorCode, "Forbidden")
		expect.truthy(deepEqual(state.hqPlacement, before))
		-- The own spot passes (revision +1); 10 per 10 s (the replay counted), the 11th is RateLimited.
		for _ = 3, 10 do
			local revisionBefore = state.revision
			expect.truthy(moveHq(service, 77, V0).ok)
			expect.equal(state.revision, revisionBefore + 1)
		end
		expect.equal(moveHq(service, 77, V0).errorCode, "RateLimited")
		expect.equal(calls, 9)
	end)

	t.test("guard", function()
		local service, state = setup()
		local calls = 0
		service:setHqMovedHandler(function()
			calls += 1
		end)
		local busy = true
		service:setHqMoveGuard(function(companyId: string): boolean
			expect.equal(companyId, COMPANY)
			return busy
		end)
		local before = deepCopy(state.hqPlacement)
		local revision = state.revision
		local refused = moveHq(service, 42, V0)
		expect.equal(refused.errorCode, "HqBusy")
		expect.truthy(deepEqual(state.hqPlacement, before))
		expect.equal(state.revision, revision)
		expect.equal(calls, 0)
		-- A guard error counts as busy.
		service:setHqMoveGuard(function(): boolean
			error("boom")
		end)
		expect.equal(moveHq(service, 42, V0).errorCode, "HqBusy")
		busy = false
		service:setHqMoveGuard(function(): boolean
			return busy
		end)
		expect.truthy(moveHq(service, 42, V0).ok)
		expect.equal(calls, 1)
		-- The server checks the saved state: a blocked spot is refused.
		expect.equal(moveHq(service, 42, { x = -6, z = -4, yaw = 0 }).errorCode, "KeepClear")
	end)
end

--!strict
-- The free fixture move (CM2-32/33b; CM2-LAYOUTFREE-b, docs/plans/CM2-LAYOUTFREE-b.md): a mixin
-- that CompanyStateService installs. Fixture.Move runs inside _dispatch (idempotency, members and
-- limits come from handle); the spot check lives in shared/HqMove.lua and always reads the saved
-- state. The guard (main.server: a customer at the checkout, a tree at the netting machine)
-- refuses a move with HqBusy or NetBusy; trusted server code (the world, the staff posts) follows
-- every move through the handler.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local HqFrame = require(Shared:WaitForChild("HqFrame"))
local HqMove = require(Shared:WaitForChild("HqMove"))
local Progression = require(Shared:WaitForChild("Progression"))

local CompanyHqMove = {}

function CompanyHqMove.install(CompanyStateService)
	-- H6: the guard says whether the fixture `fixtureId` of the plot is busy; nil = never busy.
	function CompanyStateService:setFixtureMoveGuard(fn: (companyId: string, fixtureId: string) -> boolean)
		self._fixtureMoveGuard = fn
	end

	function CompanyStateService:setFixtureMovedHandler(fn: (
		companyId: string,
		layout: HqFrame.Layout,
		hqLevel: number
	) -> ())
		self._fixtureMoved = fn
	end

	-- Fixture.Move {fixtureId, x, z, yaw}: a guard error counts as busy.
	function CompanyStateService:_moveFixture(state, payload, companyId: string): (boolean, any)
		local guard = self._fixtureMoveGuard
		local busy = false
		if guard ~= nil then
			local ok, result = pcall(guard, companyId, payload.fixtureId)
			busy = not ok or result == true
		end
		return HqMove.move(state, payload, busy)
	end

	function CompanyStateService:_notifyFixtureMoved(companyId: string, session)
		local handler = self._fixtureMoved
		if handler and self._sessions[companyId] == session then
			local state = session.state
			local ok, err = pcall(handler, companyId, HqFrame.layoutOf(state), Progression.hqLevel(state))
			if not ok then
				warn(string.format("[ChristmasMarket2] fixture sync failed for %s: %s", companyId, tostring(err)))
			end
		end
	end

	-- The fixture layout of the loaded save for the NPC directors; nil without a session. Read-only.
	function CompanyStateService:npcLayout(companyId: string): HqFrame.Layout?
		local session = self._sessions[companyId]
		if not session then
			return nil
		end
		return HqFrame.layoutOf(session.state)
	end

	-- Studio test instrument only (StudioTestService fixturePlacement): sets one fixture's spot
	-- without checks; a nil `fixtureId` resets every fixture to the default layout.
	function CompanyStateService:setFixtureForTest(
		companyId: string,
		fixtureId: string?,
		spot: HqFrame.Placement?
	): boolean
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		if fixtureId ~= nil and (not HqFrame.isFixtureId(fixtureId) or not HqFrame.isPlacement(spot)) then
			return false
		end
		local entered = self:_withSession(companyId, session, function(state)
			if fixtureId == nil then
				state.fixtures = HqFrame.defaultLayout()
			else
				local value = spot :: HqFrame.Placement
				state.fixtures = HqFrame.layoutOf(state)
				state.fixtures[fixtureId] = { x = value.x, z = value.z, yaw = value.yaw }
			end
			state.revision += 1
			session.dirty = true
			return true
		end)
		if entered then
			self:_notifyFixtureMoved(companyId, session)
		end
		return entered
	end
end

return CompanyHqMove

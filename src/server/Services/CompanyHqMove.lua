--!strict
-- The free HQ move (CM2-32/33b, docs/plans/CM2-32-33b.md): a mixin that CompanyStateService
-- installs. Hq.Move runs inside _dispatch (idempotency, members and limits come from handle); the
-- spot check lives in shared/HqMove.lua and always reads the saved state. The guard (main.server:
-- a customer at the checkout) refuses a move with HqBusy; trusted server code (the world, the
-- staff posts) follows every move through the handler.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local HqFrame = require(Shared:WaitForChild("HqFrame"))
local HqMove = require(Shared:WaitForChild("HqMove"))
local Progression = require(Shared:WaitForChild("Progression"))

local CompanyHqMove = {}

function CompanyHqMove.install(CompanyStateService)
	-- H6: the guard says whether the plot's checkout is busy; nil = never busy.
	function CompanyStateService:setHqMoveGuard(fn: (companyId: string) -> boolean)
		self._hqMoveGuard = fn
	end

	function CompanyStateService:setHqMovedHandler(fn: (companyId: string, hq: any, hqLevel: number) -> ())
		self._hqMoved = fn
	end

	-- Hq.Move {x, z, yaw}: a guard error counts as busy.
	function CompanyStateService:_moveHq(state, payload, companyId: string): (boolean, any)
		local guard = self._hqMoveGuard
		local busy = false
		if guard ~= nil then
			local ok, result = pcall(guard, companyId)
			busy = not ok or result == true
		end
		return HqMove.move(state, payload, busy)
	end

	function CompanyStateService:_notifyHqMoved(companyId: string, session)
		local handler = self._hqMoved
		if handler and self._sessions[companyId] == session then
			local state = session.state
			local ok, err = pcall(handler, companyId, HqFrame.of(state), Progression.hqLevel(state))
			if not ok then
				warn(string.format("[ChristmasMarket2] hq sync failed for %s: %s", companyId, tostring(err)))
			end
		end
	end

	-- The HQ frame of the loaded save for the NPC directors; nil without a session. Read-only.
	function CompanyStateService:npcHqPlacement(companyId: string): HqFrame.Placement?
		local session = self._sessions[companyId]
		if not session then
			return nil
		end
		return HqFrame.of(session.state)
	end

	-- Studio test instrument only (StudioTestService hqPlacement): sets the frame without checks;
	-- nil = the default frame.
	function CompanyStateService:setHqPlacementForTest(companyId: string, spot: HqFrame.Placement?): boolean
		local session = self._sessions[companyId]
		if not session or not session.healthy then
			return false
		end
		local value = if spot ~= nil then { x = spot.x, z = spot.z, yaw = spot.yaw } else HqFrame.default()
		local entered = self:_withSession(companyId, session, function(state)
			state.hqPlacement = value
			state.revision += 1
			session.dirty = true
			return true
		end)
		if entered then
			self:_notifyHqMoved(companyId, session)
		end
		return entered
	end
end

return CompanyHqMove

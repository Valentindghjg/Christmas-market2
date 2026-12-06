--!strict
-- Rebirth of the company service (CM2-REBIRTH, docs/plans/CM2-REBIRTH.md): a mixin that
-- CompanyStateService installs after CompanyDecorVisit. Rebirth.Confirm runs inside _dispatch
-- (idempotency, its own 2/60 s limit and the request record come from handle); every check runs
-- before the first change. The reset (RB2) restarts the market; paid things, owned decor and the
-- player's history stay (RB3-RB5). main.server.lua reloads the save afterwards (RB9).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Appeal = require(Shared:WaitForChild("Appeal"))
local BusinessState = require(Shared:WaitForChild("BusinessState"))
local CocoaMachine = require(Shared:WaitForChild("CocoaMachine"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local HqFrame = require(Shared:WaitForChild("HqFrame"))
local Progression = require(Shared:WaitForChild("Progression"))
local Rebirth = require(Shared:WaitForChild("Rebirth"))
local Receiving = require(Shared:WaitForChild("Receiving"))
local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
local SaveTolerance = require(Shared:WaitForChild("SaveTolerance"))
local Staff = require(Shared:WaitForChild("Staff"))

local CompanyRebirth = {}

-- RB5: the placed decor (not the cocoa machine) per item id, or nil when a crate would go over
-- Advent.DecorMaxCount.
local function decorReturns(state): ({ [string]: number }?, number)
	local returns: { [string]: number } = {}
	local total = 0
	for _, entry in ipairs(state.decorPlacements) do
		if type(entry) == "table" and type(entry.itemId) == "string" and not CocoaMachine.isMachine(entry.itemId) then
			returns[entry.itemId] = (returns[entry.itemId] or 0) + 1
			total += 1
		end
	end
	for itemId, count in pairs(returns) do
		local have = state.decorInventory[itemId]
		if (if type(have) == "number" then have else 0) + count > GameConfig.Advent.DecorMaxCount then
			return nil, 0
		end
	end
	return returns, total
end

function CompanyRebirth.install(CompanyStateService)
	-- RB6: how many players are on the save on this server (main.server.lua: saveSlots:playersOn).
	function CompanyStateService:setRebirthPresenceHandler(handler: ((companyId: string) -> number)?)
		self._rebirthPresence = handler
	end

	function CompanyStateService:_rebirthPresenceOf(companyId: string): number
		local handler = self._rebirthPresence
		if handler == nil then
			return 1
		end
		local ok, count = pcall(handler, companyId)
		if not ok or type(count) ~= "number" then
			return math.huge -- unknown: never reset a save someone else may be playing
		end
		return count
	end

	-- Rebirth.Confirm {rebirths}: every check before the first change, then RB5, RB2 and the new record.
	function CompanyStateService:_rebirth(state, userId: number, payload, companyId: string): (boolean, any)
		local config = GameConfig.Rebirth
		if state.members[SaveProfile.userIdText(userId)] ~= "Owner" then
			return false, "OwnerOnly"
		end
		local count = Rebirth.count(state)
		if payload.rebirths ~= count then
			return false, "StaleRebirth"
		end
		if count >= config.MaxRebirths then
			return false, "MaxRebirths"
		end
		if Progression.hqLevel(state) < config.RequiredHqLevel then
			return false, "NotEligible"
		end
		if self:_rebirthPresenceOf(companyId) > 1 then
			return false, "TeamOnline"
		end
		local returns, decorReturned = decorReturns(state)
		if returns == nil then
			return false, "DecorFull"
		end

		-- RB5: placed decor back into the crate; a placed cocoa machine stays owned (its flag).
		for itemId, returned in pairs(returns) do
			local have = state.decorInventory[itemId]
			state.decorInventory[itemId] = (if type(have) == "number" then have else 0) + returned
		end
		state.decorPlacements = {}
		SaveTolerance.afterRebirth(state) -- A7: the held parts the reset covers go, paid parts stay

		-- RB2 / RB4: the market starts over; the paid cash on hand stays.
		local keptPaidCash = math.min(state.cash, state.rebirth.paidCash)
		state.cash = GameConfig.StartingCash + keptPaidCash
		state.progression = Progression.new()
		state.layout = { placements = {} }
		state.fixtures = HqFrame.defaultLayout() -- CM2-LAYOUTFREE-b: every fixture back at its default, before the break area
		state.reservations = {}
		state.pendingOrders = {}
		state.customerOrders = {}
		state.bays = Receiving.newBays()
		state.supplier = BusinessState.newSupplier()
		state.staff = { Cashier = 0, LotWorker = 0, LotManager = 0 }
		state.staffEnergy = Staff.newEnergy()
		state.breakArea = Staff.defaultBreakArea(state)
		state.appeal = Appeal.new()
		state.onboarding.starterGranted = false
		BusinessState.grantStarter(state)

		local rebirths = count + 1
		-- A9: unknown keys of a newer build's record stay.
		state.rebirth.count = rebirths
		state.rebirth.paidCash = 0
		BusinessState.record(state, "Rebirth", 0)
		return true,
			{
				rebirths = rebirths,
				multiplier = Rebirth.multiplierFor(rebirths),
				cash = state.cash,
				keptPaidCash = keptPaidCash,
				decorReturned = decorReturned,
			}
	end
end

return CompanyRebirth

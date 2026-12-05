--!strict
-- Rebirth (CM2-REBIRTH, docs/plans/CM2-REBIRTH.md): pure logic over the save field
-- `rebirth = { count, paidCash }` (schema 33). count: rebirths done, 0..MaxRebirths; each one adds
-- BonusPerRebirth to the sale cash multiplier. paidCash: cash granted by Robux receipts since the
-- last rebirth (RB4); a rebirth keeps min(cash, paidCash). No Roblox types.
local GameConfig = require(script.Parent.GameConfig)
local Progression = require(script.Parent.Progression)
local ShopConfig = require(script.Parent.ShopConfig)

local Rebirth = {}

export type Record = { count: number, paidCash: number }
export type View = {
	count: number,
	max: number,
	multiplier: number,
	nextMultiplier: number?,
	eligible: boolean,
	reason: string?,
	requiredHqLevel: number,
}

local function config()
	return GameConfig.Rebirth
end

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

local function inRange(value: unknown, minimum: number, maximum: number): boolean
	return isFiniteInteger(value) and (value :: number) >= minimum and (value :: number) <= maximum
end

function Rebirth.new(): Record
	return { count = 0, paidCash = 0 }
end

-- Exactly { count, paidCash }, integers in range.
function Rebirth.isValid(value: unknown): boolean
	if type(value) ~= "table" then
		return false
	end
	for key in pairs(value :: { [unknown]: unknown }) do
		if key ~= "count" and key ~= "paidCash" then
			return false
		end
	end
	local record = value :: any
	return inRange(record.count, 0, config().MaxRebirths) and inRange(record.paidCash, 0, config().MaxPaidCash)
end

-- The rebirths done; 0 when the save has no rebirth record.
function Rebirth.count(state: any): number
	local record = if type(state) == "table" then state.rebirth else nil
	if type(record) ~= "table" or not isFiniteInteger(record.count) then
		return 0
	end
	return record.count
end

function Rebirth.multiplierFor(n: number): number
	return 1 + config().BonusPerRebirth * n
end

function Rebirth.multiplier(state: any): number
	return Rebirth.multiplierFor(Rebirth.count(state))
end

-- 1.5 -> "1.5", 2 -> "2".
function Rebirth.format(m: number): string
	return string.format("%g", m)
end

-- RB4 migration (PROVISIONAL): the cash of every owned product with a cash grant, at today's grant.
function Rebirth.backfillPaidCash(purchases: unknown): number
	if type(purchases) ~= "table" then
		return 0
	end
	local owned = (purchases :: any).owned
	if type(owned) ~= "table" then
		return 0
	end
	local total = 0
	for _, product in ipairs(ShopConfig.Products) do
		local grant = product.grant
		local cash = if type(grant) == "table" then grant.cash else nil
		local count = owned[product.key]
		if type(cash) == "number" and cash > 0 and isFiniteInteger(count) and count >= 0 then
			total += count * cash
		end
	end
	return math.clamp(total, 0, config().MaxPaidCash)
end

-- Schema 29 -> 33: no rebirth yet, paid cash backfilled.
function Rebirth.migrated(state: any): Record
	return { count = 0, paidCash = Rebirth.backfillPaidCash(if type(state) == "table" then state.purchases else nil) }
end

-- On load: a missing record becomes a fresh one; anything else is left for validate.
function Rebirth.normalize(state: any)
	if type(state) == "table" and state.rebirth == nil then
		state.rebirth = Rebirth.new()
	end
end

-- RB4: cash granted by a Robux receipt counts as paid cash (capped).
function Rebirth.notePaidCash(state: any, cash: unknown)
	local record = if type(state) == "table" then state.rebirth else nil
	if type(record) ~= "table" or not isFiniteInteger(record.paidCash) then
		return
	end
	if not isFiniteInteger(cash) or (cash :: number) <= 0 then
		return
	end
	record.paidCash = math.min(record.paidCash + (cash :: number), config().MaxPaidCash)
end

-- The Lot Manager card. reason in priority order: "Max", "HqLocked", "OwnerOnly"; nil = eligible.
function Rebirth.view(state: any, isOwner: boolean): View
	local count = Rebirth.count(state)
	local max = config().MaxRebirths
	local reason: string? = nil
	if count >= max then
		reason = "Max"
	elseif Progression.hqLevel(state) < config().RequiredHqLevel then
		reason = "HqLocked"
	elseif not isOwner then
		reason = "OwnerOnly"
	end
	return {
		count = count,
		max = max,
		multiplier = Rebirth.multiplierFor(count),
		nextMultiplier = if count < max then Rebirth.multiplierFor(count + 1) else nil,
		eligible = reason == nil,
		reason = reason,
		requiredHqLevel = config().RequiredHqLevel,
	}
end

-- Amendment 1 A2: the panel's done text; a failed reload still means the rebirth is done.
function Rebirth.doneKey(data: any): string
	if type(data) == "table" and data.reloaded == false then
		return "rebirthReloadFailed"
	end
	return "rebirthDoneToast"
end

return Rebirth

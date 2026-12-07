--!strict
-- Pure text mapping for the Lot Manager's Land tab (CM2-G9b, docs/archive/plans/CM2-G9b.md). Turns the
-- server's `progression` summary (Progression.summary) into `{key, args}` lines; the tab only
-- localizes and shows them. No requirement is computed here.
local GameConfig = require(script.Parent.GameConfig)
local Localization = require(script.Parent.Localization)
local UiTheme = require(script.Parent.UiTheme)

local LandView = {}

export type Line = { key: string, args: { any }, met: boolean? }
export type Request = (string, { [string]: any }) -> any

-- CM2-LMSTYLE-c: per ladder kind, the buy request and the payload field that carries the target level.
LandView.BUY_ACTIONS = {
	LotExpansion = { action = "Progression.BuyLotExpansion", field = "level" },
	Parking = { action = "Progression.BuyParking", field = "tier" },
	HQ = { action = "Progression.BuyHQ", field = "level" },
	ElectricNetter = { action = "Progression.BuyElectricNetter", field = "level" }, -- CM2-NET4
} :: { [string]: { action: string, field: string } }

LandView.ERROR_KEYS = {
	AlreadyOwned = "landErrorOwned",
	NotNextLevel = "landErrorOrder",
	PrerequisitesNotMet = "landErrorRequirements",
	InsufficientReputation = "landErrorReputation",
	InsufficientFunds = "insufficientFunds",
	RateLimited = "saveErrorRateLimited",
	HqLevelTooLow = "landErrorRequirements", -- CM2-NET4
}

local function money(value: number): string
	return "$" .. UiTheme.formatMoney(value)
end

local function hasKey(key: string): boolean
	return Localization.Strings.en[key] ~= nil
end

function LandView.levelNameKey(id: string?): string
	if id == nil then
		return "landLevel_Starter"
	end
	return "landLevel_" .. id
end

function LandView.hqNameKey(id: string): string
	return "hq_" .. id
end

function LandView.rowLine(row: any): Line
	local id = tostring(row.id)
	local met = row.met == true
	local key = "landRow" .. id
	if not hasKey(key) then
		return { key = "landRowUnknown", args = { id }, met = met }
	end
	local args: { any }
	if id == "Cash" then
		args = { money(row.have), money(row.need) }
	elseif id == "LotManager" then
		args = {}
	elseif met and type(row.have) == "number" and type(row.need) == "number" then
		args = { math.min(row.have, row.need), row.need } -- CM2-AUDITFIX1g (B-18): never "6 of 5"
	else
		args = { row.have, row.need }
	end
	return { key = key, args = args, met = met }
end

-- CM2-AUDITFIX1e Amendment 1 (AU-31): base chat 2026-12-07, the Elf Workshop stays hidden until CM2-WORKSHOP ships.
LandView.ShowWorkshop = false

-- CM2-AUDITFIX1e Amendment 1: true for an unlock the Land tab does not list while the workshop is hidden.
function LandView.hiddenUnlock(unlock: any): boolean
	return not LandView.ShowWorkshop and tostring(unlock.id) == "ElfWorkshop"
end

function LandView.unlockLine(unlock: any): Line
	local id = tostring(unlock.id)
	local key = "landUnlock" .. id .. (if unlock.active == true then "" else "Soon")
	if not hasKey(key) then
		return { key = "landRowUnknown", args = { id } }
	end
	return { key = key, args = if type(unlock.value) == "number" then { unlock.value } else {} }
end

function LandView.statusLine(kind: string, section: any): Line
	if kind == "LotExpansion" then
		local level: number = section.level
		local id: string? = if level > 0 then GameConfig.Progression.LotExpansion.levels[level].id else nil
		return {
			key = "landLotStatus",
			args = { { nameKey = LandView.levelNameKey(id) }, level, section.maxLevel, section.storage },
		}
	elseif kind == "Parking" then
		if section.spaces == 1 then
			return { key = "landParkingStatusOne", args = { section.tier, section.maxTier } }
		end
		return { key = "landParkingStatus", args = { section.tier, section.maxTier, section.spaces } }
	elseif kind == "ElectricNetter" then -- CM2-NET4
		return { key = if section.owned == true then "landNetOwned" else "landNetManual", args = {} }
	end
	return {
		key = "landHqStatus",
		args = { section.level, section.maxLevel, { nameKey = LandView.hqNameKey(section.id) } },
	}
end

function LandView.nextLine(kind: string, offer: any?): Line
	if offer == nil then
		return { key = "landMaxed", args = {} }
	end
	if kind == "LotExpansion" then
		return {
			key = "landNextLot",
			args = { offer.target, { nameKey = LandView.levelNameKey(offer.id) }, money(offer.cashCost) },
		}
	elseif kind == "Parking" then
		local spaces = 0
		for _, unlock in ipairs(offer.unlocks) do
			if unlock.id == "ParkingSpaces" and type(unlock.value) == "number" then
				spaces = unlock.value
			end
		end
		return { key = "landNextParking", args = { offer.target, spaces, money(offer.cashCost) } }
	elseif kind == "ElectricNetter" then -- CM2-NET4
		return { key = "landNextNet", args = { money(offer.cashCost) } }
	end
	return {
		key = "landNextHq",
		args = { { nameKey = LandView.hqNameKey(offer.id) }, money(offer.cashCost) },
	}
end

-- Sends the buy request of `kind` for the target level or tier; an unknown kind sends nothing.
function LandView.requestBuy(request: Request, kind: string, target: number): any
	local spec = LandView.BUY_ACTIONS[kind]
	if spec == nil then
		return nil
	end
	local payload: { [string]: any } = {}
	payload[spec.field] = target
	return request(spec.action, payload)
end

-- The Buy button's state and whether it can be tapped: Hidden, Loading, NotReady, Confirm or Buy.
function LandView.buttonState(offer: any?, confirming: boolean, busy: boolean): (string, boolean)
	if offer == nil then
		return "Hidden", false
	end
	if busy then
		return "Loading", false
	end
	if offer.ready ~= true then
		return "NotReady", false
	end
	if confirming then
		return "Confirm", true
	end
	return "Buy", true
end

return LandView

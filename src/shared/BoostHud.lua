--!strict
-- CM2-BOOSTHUD (docs/plans/CM2-BOOSTHUD.md): the HUD chip of a timed boost (Cash Rush). Pure rules: the
-- timed-boost list, the countdown text, the client's countdown between server ticks, the server's attribute
-- value and when the chip may show. Passes are never listed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))

local BoostHud = {}

export type Timed = {
	key: string,
	attribute: string,
	product: string,
	art: string,
	icon: string,
	nameKey: string,
}

export type VisibleContext = {
	hudVisible: boolean,
	detailsOpen: boolean,
	compact: boolean,
	heldModal: string?,
	tutorialStep: any,
}

-- The timed boosts that get a chip; the player attribute carries the seconds left on the active save.
BoostHud.Timed = table.freeze({
	table.freeze({
		key = "CashX2",
		attribute = "CashRushLeft",
		product = "BoostCashX2",
		art = "art_boost_cash",
		icon = "timer",
		nameKey = "boostChipCashX2",
	}),
}) :: { Timed }

-- Seconds between the server's attribute refreshes (a grant shows within 1 s).
BoostHud.RefreshSeconds = 1

-- "mm:ss" below one hour, else "h:mm:ss"; floored, at least 0.
function BoostHud.formatLeft(seconds: number): string
	local value = if type(seconds) == "number" and seconds == seconds then math.floor(seconds) else 0
	if value <= 0 then
		value = 0
	end
	if value < 3600 then
		return string.format("%02d:%02d", value // 60, value % 60)
	end
	return string.format("%d:%02d:%02d", value // 3600, (value % 3600) // 60, value % 60)
end

-- The seconds the chip shows: the server value counted down by the client's elapsed time, at most one
-- server tick ahead; 0 unless `left` is a finite number above 0.
function BoostHud.shownSeconds(left: any, elapsed: number, tick: number): number
	if type(left) ~= "number" or left ~= left or left == math.huge or left <= 0 then
		return 0
	end
	local passed = if type(elapsed) == "number" and elapsed == elapsed then math.floor(elapsed) else 0
	local ahead = math.clamp(passed, 0, math.max(0, tick))
	return math.max(0, math.floor(left) - ahead)
end

-- The attribute value the server writes: non-numbers and NaN are 0, else floored into 0..BoostHardCapSeconds.
function BoostHud.serverValue(seconds: any): number
	if type(seconds) ~= "number" or seconds ~= seconds then
		return 0
	end
	return math.clamp(math.floor(seconds), 0, ShopConfig.BoostHardCapSeconds)
end

-- Whether the chips may show: with the HUD, without the sign details, and not where the phone tutorial bar
-- docks into their slot (compact, Stocking held, tutorial running; Tutorial.client.lua).
function BoostHud.visible(ctx: VisibleContext): boolean
	local step = ctx.tutorialStep
	local tutorialActive = type(step) == "string" and step ~= "Done" and step ~= "Skipped"
	return ctx.hudVisible
		and not ctx.detailsOpen
		and not (ctx.compact and ctx.heldModal == "Stocking" and tutorialActive)
end

return table.freeze(BoostHud)

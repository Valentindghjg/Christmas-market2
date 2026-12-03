--!strict
-- CM2-GOALPOP: pure state of the HUD goal banner (which goal keys were already shown, how long the
-- current one still pops) and of the Quests tile's "unseen quest" set. No Roblox services.
local GoalPop = {}

export type Banner = {
	key: string?,
	shown: { [string]: boolean },
	remaining: number,
	sticky: boolean,
}

export type Seen = { ids: { [string]: boolean } }

function GoalPop.newBanner(): Banner
	return { key = nil, shown = {}, remaining = 0, sticky = false }
end

-- Sets the current goal key. Returns true when the key is new and starts its pop of `seconds`.
function GoalPop.setKey(b: Banner, key: string?, seconds: number, sticky: boolean): boolean
	b.sticky = sticky and key ~= nil
	if key == b.key then
		return false
	end
	b.key = key
	if key ~= nil and not b.shown[key] then
		b.shown[key] = true
		b.remaining = seconds
		return true
	end
	b.remaining = 0
	return false
end

-- The pop runs only while the card could show.
function GoalPop.tick(b: Banner, dt: number, canShow: boolean)
	if canShow and not b.sticky then
		b.remaining = math.max(0, b.remaining - dt)
	end
end

function GoalPop.showing(b: Banner): boolean
	return b.key ~= nil and (b.sticky or b.remaining > 0)
end

function GoalPop.replay(b: Banner, seconds: number)
	if b.key ~= nil then
		b.remaining = seconds
	end
end

function GoalPop.ladderKey(goal: any): string
	local key = "ladder:" .. tostring(goal.step)
	if goal.complete == true then
		key ..= ":collect"
	end
	return key
end

function GoalPop.questId(period: any, slot: any): string
	return tostring(period) .. ":" .. tostring(slot)
end

function GoalPop.newSeen(): Seen
	return { ids = {} }
end

-- Ids of the quest-board rows that are neither claimed nor locked; empty on a malformed board.
function GoalPop.activeIds(board: any): { string }
	local ids: { string } = {}
	if type(board) ~= "table" or type(board.quests) ~= "table" then
		return ids
	end
	for _, row in ipairs(board.quests) do
		if type(row) == "table" and row.claimed ~= true and row.locked ~= true then
			table.insert(ids, GoalPop.questId(board.period, row.slot))
		end
	end
	return ids
end

function GoalPop.markSeen(seen: Seen, board: any)
	for _, id in ipairs(GoalPop.activeIds(board)) do
		seen.ids[id] = true
	end
end

function GoalPop.unseenCount(seen: Seen, board: any): number
	local count = 0
	for _, id in ipairs(GoalPop.activeIds(board)) do
		if not seen.ids[id] then
			count += 1
		end
	end
	return count
end

return GoalPop

--!strict
-- CM2-UISKIN: pure state machine of the UI skin preload (no services, no clock). UiSkins drives it: each
-- round preloads the pending pieces, records the fetch result per piece, and endRound either schedules a
-- retry or settles. A settled preload never changes again; pieces still pending then become failed.
local SkinPreload = {}

export type Status = "pending" | "ready" | "failed"
export type Config = { maxAttempts: number, attemptTimeout: number, retryDelays: { number } }
export type State = {
	config: Config,
	names: { string },
	status: { [string]: Status },
	reasons: { [string]: string },
	answered: { [string]: boolean },
	round: number,
	settled: boolean,
}
export type Report = {
	done: boolean,
	round: number,
	total: number,
	ready: number,
	pending: { string },
	failed: { string },
	reasons: { [string]: string },
}

-- Seconds; PROVISIONAL. Worst case to settle: 10 + 4 + 10 + 15 + 10 = 49 s.
SkinPreload.Defaults = { maxAttempts = 3, attemptTimeout = 10, retryDelays = { 4, 15 } } :: Config

function SkinPreload.new(names: { string }, config: Config?): State
	local seen: { [string]: boolean } = {}
	local list: { string } = {}
	local status: { [string]: Status } = {}
	for _, name in ipairs(names) do
		if not seen[name] then
			seen[name] = true
			table.insert(list, name)
			status[name] = "pending"
		end
	end
	table.sort(list)
	return {
		config = if config then config else SkinPreload.Defaults,
		names = list,
		status = status,
		reasons = {},
		answered = {},
		round = 0,
		settled = (#list == 0),
	}
end

local function pendingNames(state: State): { string }
	local list: { string } = {}
	for _, name in ipairs(state.names) do
		if state.status[name] == "pending" then
			table.insert(list, name)
		end
	end
	return list
end

-- Starts the next round and returns the sorted names to preload ({} once settled).
function SkinPreload.beginRound(state: State): { string }
	if state.settled then
		return {}
	end
	state.round += 1
	state.answered = {}
	return pendingNames(state)
end

-- Records one fetch result. A success counts in any round; a non-success only for the current round.
-- Returns true when the state changed.
function SkinPreload.record(state: State, name: string, round: number, result: string): boolean
	if state.settled or state.status[name] ~= "pending" then
		return false
	end
	if result == "Success" then
		state.status[name] = "ready"
		state.reasons[name] = nil
		state.answered[name] = true
		return true
	end
	if round ~= state.round then
		return false
	end
	state.reasons[name] = result
	state.answered[name] = true
	return true
end

-- True when every name still pending has an answer in this round.
function SkinPreload.roundComplete(state: State): boolean
	for _, name in ipairs(state.names) do
		if state.status[name] == "pending" and not state.answered[name] then
			return false
		end
	end
	return true
end

-- Closes the round. Returns the delay before the next round, or nil once settled.
function SkinPreload.endRound(state: State): number?
	local pending = pendingNames(state)
	for _, name in ipairs(pending) do
		if not state.answered[name] then
			state.reasons[name] = "TimedOut"
		end
	end
	if #pending == 0 or state.round >= state.config.maxAttempts then
		for _, name in ipairs(pending) do
			state.status[name] = "failed"
		end
		state.settled = true
		return nil
	end
	local delays = state.config.retryDelays
	local delay = delays[state.round]
	if delay == nil then
		delay = delays[#delays]
	end
	return if delay ~= nil then delay else 0
end

function SkinPreload.isReady(state: State, name: string): boolean
	return state.status[name] == "ready"
end

function SkinPreload.report(state: State): Report
	local ready = 0
	local pending: { string } = {}
	local failed: { string } = {}
	for _, name in ipairs(state.names) do
		local status = state.status[name]
		if status == "ready" then
			ready += 1
		elseif status == "pending" then
			table.insert(pending, name)
		else
			table.insert(failed, name)
		end
	end
	return {
		done = state.settled,
		round = state.round,
		total = #state.names,
		ready = ready,
		pending = pending,
		failed = failed,
		reasons = table.clone(state.reasons),
	}
end

return SkinPreload

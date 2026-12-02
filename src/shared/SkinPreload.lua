--!strict
-- CM2-UISKIN, CM2-SKINRETRY: pure state machine of the UI skin preload (no services, no clock). UiSkins
-- drives it: each round preloads the pieces not ready yet, records the fetch result per piece, and endRound
-- returns the delay before the next round. Fast phase: maxAttempts rounds (retryDelays between them); pieces
-- still not loaded then become failed and the preload is settled (done). Slow phase: failed pieces keep being
-- retried with slowDelays (the last entry repeats) until every piece is ready; a Success is accepted in any
-- round and any phase, and ready pieces are never requested again.
local SkinPreload = {}

export type Status = "pending" | "ready" | "failed"
export type Config = {
	maxAttempts: number,
	attemptTimeout: number,
	retryDelays: { number },
	slowDelays: { number },
	slowAttemptTimeout: number,
}
export type State = {
	config: Config,
	names: { string },
	status: { [string]: Status },
	reasons: { [string]: string },
	answered: { [string]: boolean },
	round: number,
	settled: boolean,
	newlyReady: number,
	warned: boolean,
}
export type Report = {
	done: boolean,
	complete: boolean,
	round: number,
	total: number,
	ready: number,
	pending: { string },
	failed: { string },
	reasons: { [string]: string },
}

-- Seconds; PROVISIONAL. Worst case to settle (fast phase): 10 + 4 + 10 + 15 + 10 = 49 s. Slow phase delays
-- after rounds 3, 4, 5, ...: 30, 60, 120, 300, 300, ...
SkinPreload.Defaults = {
	maxAttempts = 3,
	attemptTimeout = 10,
	retryDelays = { 4, 15 },
	slowDelays = { 30, 60, 120, 300 },
	slowAttemptTimeout = 30,
} :: Config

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
		newlyReady = 0,
		warned = false,
	}
end

local function openNames(state: State): { string }
	local list: { string } = {}
	for _, name in ipairs(state.names) do
		if state.status[name] ~= "ready" then
			table.insert(list, name)
		end
	end
	return list
end

-- True when every name is ready (true for an empty list).
function SkinPreload.isComplete(state: State): boolean
	for _, name in ipairs(state.names) do
		if state.status[name] ~= "ready" then
			return false
		end
	end
	return true
end

-- Starts the next round and returns the sorted names to preload (the names not ready yet; {} once complete).
function SkinPreload.beginRound(state: State): { string }
	if SkinPreload.isComplete(state) then
		return {}
	end
	state.round += 1
	state.answered = {}
	return openNames(state)
end

-- Records one fetch result. A success counts in any round and phase; a non-success only for the current
-- round. Returns true when the state changed.
function SkinPreload.record(state: State, name: string, round: number, result: string): boolean
	local status = state.status[name]
	if status == nil or status == "ready" then
		return false
	end
	if result == "Success" then
		state.status[name] = "ready"
		state.reasons[name] = nil
		state.answered[name] = true
		state.newlyReady += 1
		return true
	end
	if round ~= state.round then
		return false
	end
	state.reasons[name] = result
	state.answered[name] = true
	return true
end

-- True when every name not ready has an answer in this round.
function SkinPreload.roundComplete(state: State): boolean
	for _, name in ipairs(state.names) do
		if state.status[name] ~= "ready" and not state.answered[name] then
			return false
		end
	end
	return true
end

-- Closes the round. Returns the delay before the next round, or nil when nothing is left to load (or, with
-- an empty slowDelays, when the fast phase is over and there is no slow phase).
function SkinPreload.endRound(state: State): number?
	local open = openNames(state)
	for _, name in ipairs(open) do
		if not state.answered[name] then
			state.reasons[name] = "TimedOut"
		end
	end
	local config = state.config
	if #open == 0 then
		state.settled = true
		return nil
	end
	if not state.settled then
		if state.round < config.maxAttempts then
			local delays = config.retryDelays
			local delay = delays[state.round]
			if delay == nil then
				delay = delays[#delays]
			end
			return if delay ~= nil then delay else 0
		end
		for _, name in ipairs(open) do
			state.status[name] = "failed"
		end
		state.settled = true
		return config.slowDelays[1]
	end
	local slow = config.slowDelays
	if #slow == 0 then
		return nil
	end
	return slow[math.min(state.round - config.maxAttempts + 1, #slow)]
end

-- Seconds a round waits for answers: attemptTimeout in the fast phase, slowAttemptTimeout after it.
function SkinPreload.roundTimeout(state: State): number
	if state.round <= state.config.maxAttempts then
		return state.config.attemptTimeout
	end
	return state.config.slowAttemptTimeout
end

-- Number of pieces that became ready since the last call (resets the counter).
function SkinPreload.takeNewlyReady(state: State): number
	local count = state.newlyReady
	state.newlyReady = 0
	return count
end

-- True once: when the fast phase is over and at least one piece failed.
function SkinPreload.shouldWarn(state: State): boolean
	if not state.settled or state.warned then
		return false
	end
	for _, name in ipairs(state.names) do
		if state.status[name] == "failed" then
			state.warned = true
			return true
		end
	end
	return false
end

-- Studio test hook: marks every ready piece failed (reason given) and enters the slow phase. Returns how many
-- pieces changed. warned is not reset.
function SkinPreload.forceFail(state: State, reason: string): number
	local count = 0
	for _, name in ipairs(state.names) do
		if state.status[name] == "ready" then
			state.status[name] = "failed"
			state.reasons[name] = reason
			count += 1
		end
	end
	state.settled = true
	state.round = math.max(state.round, state.config.maxAttempts)
	return count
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
		complete = SkinPreload.isComplete(state),
		round = state.round,
		total = #state.names,
		ready = ready,
		pending = pending,
		failed = failed,
		reasons = table.clone(state.reasons),
	}
end

return SkinPreload

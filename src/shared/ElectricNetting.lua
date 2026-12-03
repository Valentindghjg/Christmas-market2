--!strict
-- The electric netting machine (CM2-NET4, docs/plans/CM2-NET4.md). Pure logic over a company
-- record; no Roblox types and no yields. A carried, un-netted tree is dropped into the input rack
-- (netStage "queued"), the machine nets one tree per ElectricCycleSeconds in drop order
-- ("netting") and puts it on the output rack ("netted" with rackOutAt). The queue runs on server
-- time: advance() catches up after a rejoin and pauses while the output rack is full.
local GameConfig = require(script.Parent.GameConfig)

local Netting = GameConfig.Netting

local ElectricNetting = {}

export type Lists = { input: { any }, machine: any?, output: { any } }

local function isPositiveInteger(value: unknown): boolean
	return type(value) == "number" and value == value and value == math.floor(value) and value >= 1 and value < 2 ^ 31
end

local function orders(state): { [string]: any }
	return if type(state) == "table" and type(state.customerOrders) == "table" then state.customerOrders else {}
end

function ElectricNetting.owned(state): boolean
	local progression = if type(state) == "table" then state.progression else nil
	return type(progression) == "table" and progression.electricNetter == 1
end

-- "input" (queued), "machine" (netting), "output" (on the output rack), else "pickup".
function ElectricNetting.stageOf(order): string
	if order.netStage == "queued" then
		return "input"
	end
	if order.netStage == "netting" then
		return "machine"
	end
	if order.rackOutAt ~= nil then
		return "output"
	end
	return "pickup"
end

local function byField(field: string)
	return function(a, b): boolean
		if a[field] ~= b[field] then
			return a[field] < b[field]
		end
		return a.orderNumber < b.orderNumber
	end
end

-- The input rack by (queuedAt, orderNumber), the tree in the machine (lowest netStartedAt) and the
-- output rack by (rackOutAt, orderNumber).
function ElectricNetting.lists(state): Lists
	local input, output = {}, {}
	local machine = nil
	for _, order in pairs(orders(state)) do
		local stage = ElectricNetting.stageOf(order)
		if stage == "input" then
			table.insert(input, order)
		elseif stage == "output" then
			table.insert(output, order)
		elseif stage == "machine" then
			if
				machine == nil
				or order.netStartedAt < machine.netStartedAt
				or (order.netStartedAt == machine.netStartedAt and order.orderNumber < machine.orderNumber)
			then
				machine = order
			end
		end
	end
	table.sort(input, byField("queuedAt"))
	table.sort(output, byField("rackOutAt"))
	return { input = input, machine = machine, output = output }
end

-- Finishes the machine's tree and starts the next queued one, in server time, until the machine
-- runs, the output rack is full or nothing is left. Returns the number of changes.
function ElectricNetting.advance(state, now: number): number
	local cycle = Netting.ElectricCycleSeconds
	local changes = 0
	local finishedAt: number? = nil
	for _ = 1, Netting.InputCapacity + 2 do
		local lists = ElectricNetting.lists(state)
		local machine = lists.machine
		if machine ~= nil then
			local done = machine.netStartedAt + cycle
			if now < done then
				break
			end
			if #lists.output >= Netting.OutputCapacity then
				-- paused: finishes as soon as the output rack has room (not counted as a change)
				machine.netStartedAt = now - cycle
				break
			end
			local wait = done - machine.queuedAt
			machine.netStage = "netted"
			machine.rackOutAt = done
			machine.netWaitSeconds = wait
			machine.expiresAt += wait + Netting.ReviewAllowanceSeconds
			machine.queuedAt = nil
			machine.netStartedAt = nil
			changes += 1
			finishedAt = done
		end
		local head = lists.input[1]
		if head == nil then
			break
		end
		head.netStage = "netting"
		head.netStartedAt = math.max(finishedAt or head.queuedAt, head.queuedAt)
		changes += 1
	end
	return changes
end

-- Order.Drop: the carrier puts its un-netted tree into the input rack.
function ElectricNetting.drop(state, userId: number, orderNumber: number, now: number): (boolean, any)
	if not ElectricNetting.owned(state) then
		return false, "NotOwned"
	end
	local order = if isPositiveInteger(orderNumber) then orders(state)[tostring(orderNumber)] else nil
	if order == nil then
		return false, "UnknownOrder"
	end
	if order.carriedBy ~= userId then
		return false, "NotCarrying"
	end
	if order.netStage == "netted" then
		return false, "AlreadyNetted"
	end
	if #ElectricNetting.lists(state).input >= Netting.InputCapacity then
		return false, "BucketFull"
	end
	order.carriedBy = nil
	order.netStage = "queued"
	order.netMethod = "electric"
	order.queuedAt = now
	if type(state.onboarding) == "table" then
		state.onboarding.netHintDone = true
	end
	ElectricNetting.advance(state, now)
	return true, order.orderNumber
end

return ElectricNetting

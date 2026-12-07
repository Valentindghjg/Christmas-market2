--!strict
-- CM2-TUT5: the tutorial's client sub-hints (pure, no services). The server owns the step; the
-- client reads what the player sees and asks this table for one short line (a Localization key),
-- a world pointer symbol and a GUI pointer symbol. First matching row wins (plan CM2-TUT5 step 7).
-- PROVISIONAL: the reference tutorial is not observed.
local TutorialHint = {}

export type Input = {
	step: string?,
	held: string?,
	computerOpen: boolean?,
	nearComputer: boolean?,
	hasBayTrees: boolean?,
	nearBay: boolean?,
	hasArriving: boolean?,
	customerAtCounter: boolean?,
	nearCounter: boolean?, -- CM2-AUDITFIX1b Amendment 1 (B-06c)
	hasLotTree: boolean?, -- CM2-AUDITFIX1b (A-01)
	carrying: boolean?,
	carriedNetted: boolean?,
	nearMachine: boolean?,
	hasPickupTree: boolean?,
}

export type Hint = { key: string?, world: string?, gui: string?, bar: boolean }

-- CM2-AUDITFIX1b: the post-tutorial stock coach's input and its throttle state.
export type CoachInput = {
	phase: string,
	blocked: boolean,
	hasBayTrees: boolean,
	nearBay: boolean,
	displayTrees: number,
}
export type CoachState = { shownSince: number?, cooldownUntil: number }

-- CM2-TUTDROP: a GUI target box and the arrow's placed box (pixels, relative to the ScreenGui).
export type Box = { x: number, y: number, w: number, h: number }
export type Placement = { x: number, y: number, side: "right" | "left" | "below" }

local ACTIVE = { Order = true, Stock = true, Checkout = true, Net = true, Load = true }

local function row(key: string?, world: string?, gui: string?, bar: boolean): Hint
	return { key = key, world = world, gui = gui, bar = bar }
end

local function hidden(): Hint
	return row(nil, nil, nil, false)
end

-- The Order step's rows: the computer, its prompt, then the Lot Manager button.
local function orderRow(input: Input): Hint
	if input.computerOpen == true then
		return row("tutorialOrder", nil, "LotManagerButton", true)
	end
	if input.nearComputer == true then
		return row("tutorialComputerPrompt", "Computer", nil, true)
	end
	return row("tutorialOrderMore", "Computer", nil, true)
end

-- CM2-AUDITFIX1b (A-02): Stock with no tree in a bay and none on the way.
local function stockEmpty(input: Input): boolean
	return input.hasBayTrees ~= true and input.hasArriving ~= true
end

-- The step's own row, without the held-layer rows.
local function stepRow(input: Input): Hint
	local step = input.step
	if step == "Order" then
		return orderRow(input)
	end
	if step == "Stock" then
		if input.hasBayTrees == true then
			return row(if input.nearBay == true then "tutorialStockPrompt" else "tutorialStock", "Bay", nil, true)
		end
		if input.hasArriving == true then
			return row("tutorialDelivery", "ArrivingBay", nil, true)
		end
		-- CM2-AUDITFIX1b (A-02): nothing in the bays and nothing coming: order more.
		return orderRow(input)
	end
	if step == "Checkout" then
		if input.customerAtCounter == true then
			-- CM2-AUDITFIX1b Amendment 1 (B-06c): far from the counter, walk there first.
			if input.nearCounter == false then
				return row("tutorialCheckoutGo", "Counter", nil, true)
			end
			return row("tutorialCheckout", "Counter", nil, true)
		end
		-- CM2-AUDITFIX1b (A-01): no tree left on the lot, so stock one from the bay.
		if input.hasLotTree == false and input.hasBayTrees == true then
			return row(if input.nearBay == true then "tutorialStockPrompt" else "tutorialStock", "Bay", nil, true)
		end
		return row("tutorialCheckoutWait", "Counter", nil, true)
	end
	-- Net or Load
	if input.carrying == true then
		if input.carriedNetted ~= true then
			return row(if input.nearMachine == true then "tutorialNetHold" else "tutorialNet", "NetMachine", nil, true)
		end
		return row("tutorialLoad", "Car", nil, true)
	end
	if input.hasPickupTree == true then
		return row("tutorialPickUp", "PickupTree", nil, true)
	end
	if step == "Net" then
		return row("tutorialNet", "NetMachine", nil, true)
	end
	return row("tutorialLoad", nil, nil, true)
end

function TutorialHint.pick(input: Input): Hint
	local step = input.step
	if step == nil or not ACTIVE[step] then
		return hidden()
	end
	local held = input.held
	if held ~= nil and held ~= "LotManager" and held ~= "Stocking" then
		return hidden()
	end
	if held == "LotManager" then
		-- CM2-AUDITFIX1b (A-07, A-02): the order window gets a sentence.
		if step == "Order" or (step == "Stock" and stockEmpty(input)) then
			return row("tutorialOrderCart", nil, "Supplier", true)
		end
		return row(nil, nil, "CloseLotManager", false)
	end
	if held == "Stocking" then
		if step == "Stock" then
			return row("tutorialPlace", nil, nil, true)
		end
		local hint = stepRow(input)
		hint.world = nil
		hint.bar = true
		return hint
	end
	return stepRow(input)
end

-- CM2-AUDITFIX1b (C-03): after the tutorial, "Stock your new trees!" while trees wait in a bay and
-- the lot shows few; at most `showSeconds` at a time, then `cooldownSeconds` quiet. Mutates `state`.
function TutorialHint.coach(
	input: CoachInput,
	state: CoachState,
	now: number,
	config: { displayAtMost: number, showSeconds: number, cooldownSeconds: number }
): Hint
	local want = input.phase == "Free"
		and not input.blocked
		and input.hasBayTrees
		and input.displayTrees <= config.displayAtMost
	if not want then
		if state.shownSince ~= nil then
			state.cooldownUntil = now + config.cooldownSeconds
		end
		state.shownSince = nil
		return hidden()
	end
	if now < state.cooldownUntil then
		return hidden()
	end
	if state.shownSince == nil then
		state.shownSince = now
	end
	if now - (state.shownSince :: number) >= config.showSeconds then
		state.shownSince = nil
		state.cooldownUntil = now + config.cooldownSeconds
		return hidden()
	end
	return row(if input.nearBay then "tutorialStockPrompt" else "tutorialCoachStock", "Bay", nil, true)
end

-- CM2-TUTDROP: where the GUI arrow goes next to `target`: right if it fits, else left, else below
-- (x clamped). The arrow always stays inside the screen by `margin`.
function TutorialHint.arrowPlacement(
	target: Box,
	screenW: number,
	screenH: number,
	size: number,
	gap: number,
	margin: number
): Placement
	local x: number
	local y: number
	local side: "right" | "left" | "below"
	local rightX = target.x + target.w + gap
	local leftX = target.x - gap - size
	if rightX + size <= screenW - margin then
		side, x = "right", rightX
		y = target.y + math.floor((target.h - size) / 2)
	elseif leftX >= margin then
		side, x = "left", leftX
		y = target.y + math.floor((target.h - size) / 2)
	else
		side = "below"
		x = math.clamp(target.x + target.w / 2 - size / 2, margin, math.max(margin, screenW - size - margin))
		y = target.y + target.h + gap
	end
	y = math.clamp(y, margin, math.max(margin, screenH - size - margin))
	return { x = x, y = y, side = side }
end

-- CM2-TUTDROP: how far a scroll frame must move so the item lies inside the view (0 if it does).
function TutorialHint.scrollDelta(
	itemMin: number,
	itemMax: number,
	viewMin: number,
	viewMax: number,
	pad: number
): number
	if itemMin >= viewMin and itemMax <= viewMax then
		return 0
	end
	if itemMin < viewMin then
		return itemMin - viewMin - pad
	end
	return itemMax - viewMax + pad
end

return TutorialHint

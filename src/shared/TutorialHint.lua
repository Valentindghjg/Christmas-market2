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
	carrying: boolean?,
	carriedNetted: boolean?,
	nearMachine: boolean?,
	hasPickupTree: boolean?,
}

export type Hint = { key: string?, world: string?, gui: string?, bar: boolean }

local ACTIVE = { Order = true, Stock = true, Checkout = true, Net = true, Load = true }

local function row(key: string?, world: string?, gui: string?, bar: boolean): Hint
	return { key = key, world = world, gui = gui, bar = bar }
end

local function hidden(): Hint
	return row(nil, nil, nil, false)
end

-- The step's own row, without the held-layer rows.
local function stepRow(input: Input): Hint
	local step = input.step
	if step == "Order" then
		if input.computerOpen == true then
			return row("tutorialOrder", nil, "LotManagerButton", true)
		end
		if input.nearComputer == true then
			return row("tutorialComputerPrompt", "Computer", nil, true)
		end
		return row("tutorialComputer", "Computer", nil, true)
	end
	if step == "Stock" then
		if input.hasBayTrees == true then
			return row(if input.nearBay == true then "tutorialStockPrompt" else "tutorialStock", "Bay", nil, true)
		end
		if input.hasArriving == true then
			return row("tutorialDelivery", "ArrivingBay", nil, true)
		end
		return row("tutorialDelivery", nil, nil, true)
	end
	if step == "Checkout" then
		return row(
			if input.customerAtCounter == true then "tutorialCheckout" else "tutorialCheckoutWait",
			"Counter",
			nil,
			true
		)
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
		if step == "Order" then
			return row(nil, nil, "Supplier", false)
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

return TutorialHint

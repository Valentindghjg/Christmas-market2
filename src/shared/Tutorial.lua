--!strict
-- Guided tutorial progress (CM2-49, docs/plans/CM2-49.md). Pure logic over the company
-- record's `tutorial = { step, skipped }`; the server advances it on gameplay events and the
-- client only reads the `TutorialStep` attribute. PROVISIONAL: the reference tutorial is not
-- observed.
-- CM2-ONB3 (owner 2026-11-29): hands-on order Stock -> Checkout -> Order -> Done. A new save
-- starts with starter trees in a bay, so the player places and sells a tree before ordering.
-- CM2-TUT5 (R2): the whole loop Order -> Stock -> Checkout -> Net -> Load -> Done. The old step
-- names stay, so an old save resumes on its own step (identity mapping). Starter trees stay
-- (R3): placing on "Order" catches up to "Checkout".
-- CM2-TUTDROP (base chat 2026-12-07): Stock -> Checkout -> Net -> Load -> Order -> Done; the
-- starter trees come first, the first order (still instant) comes last.
local Tutorial = {}

Tutorial.Steps = { "Stock", "Checkout", "Net", "Load", "Order", "Done" }
Tutorial.EventStep = { Ordered = "Order", Stocked = "Stock", Sold = "Checkout", Netted = "Net", Loaded = "Load" }
-- CM2-TUT5: an event below its minimum step changes nothing (an early order, netting or loading
-- before the tutorial sale).
Tutorial.MinStep = { Ordered = "Order", Netted = "Net", Loaded = "Net" }

local function stepIndex(step: any): number?
	for index, name in Tutorial.Steps do
		if name == step then
			return index
		end
	end
	return nil
end

-- CM2-SAVETOLERANT: whether `step` is a step of this build.
function Tutorial.isStep(step: unknown): boolean
	return stepIndex(step) ~= nil
end

function Tutorial.new(active: boolean): { step: string, skipped: boolean }
	return { step = if active then Tutorial.Steps[1] else "Done", skipped = false }
end

-- Valid: a known step, a boolean `skipped`, and `skipped` only on `Done`. Extra keys are ignored.
function Tutorial.isValid(value: any): boolean
	if type(value) ~= "table" then
		return false
	end
	if stepIndex(value.step) == nil or type(value.skipped) ~= "boolean" then
		return false
	end
	if value.skipped == true and value.step ~= "Done" then
		return false
	end
	return true
end

-- An event completes its step and every earlier one; events for finished steps change nothing.
-- An event with a `MinStep` advances only from that step on (CM2-TUT5).
function Tutorial.advance(state: any, event: string): boolean
	if type(state) ~= "table" or not Tutorial.isValid(state.tutorial) then
		return false
	end
	local tutorial = state.tutorial
	if tutorial.step == "Done" then
		return false
	end
	local eventStep = Tutorial.EventStep[event]
	if eventStep == nil then
		return false
	end
	local current = stepIndex(tutorial.step) :: number
	local target = stepIndex(eventStep) :: number
	local minStep = Tutorial.MinStep[event]
	if minStep ~= nil and current < (stepIndex(minStep) :: number) then
		return false
	end
	if current <= target then
		tutorial.step = Tutorial.Steps[target + 1]
		return true
	end
	return false
end

-- CM2-TUT5: a valid tutorial on "Net"/"Load" without any customer order goes back to "Checkout"
-- (the order expired or was lost), so the next customer buys again. Idempotent; true if changed.
function Tutorial.reconcile(state: any): boolean
	if type(state) ~= "table" or not Tutorial.isValid(state.tutorial) then
		return false
	end
	local step = state.tutorial.step
	if step ~= "Net" and step ~= "Load" then
		return false
	end
	if type(state.customerOrders) == "table" and next(state.customerOrders) ~= nil then
		return false
	end
	state.tutorial.step = "Checkout"
	return true
end

-- CM2-SALE1: on the Checkout step the next walking customer buys for sure (tutorial customer).
function Tutorial.guaranteesSale(state: any): boolean
	return type(state) == "table" and Tutorial.isValid(state.tutorial) and state.tutorial.step == "Checkout"
end

function Tutorial.skip(state: any): (boolean, any)
	if type(state) ~= "table" or not Tutorial.isValid(state.tutorial) then
		return false, "InvalidState"
	end
	if state.tutorial.step == "Done" then
		return false, "TutorialDone"
	end
	state.tutorial.step = "Done"
	state.tutorial.skipped = true
	return true, { step = "Done" }
end

-- The `TutorialStep` player attribute: the step, "Skipped" for a skipped tutorial, nil if invalid.
function Tutorial.attribute(state: any): string?
	if type(state) ~= "table" or not Tutorial.isValid(state.tutorial) then
		return nil
	end
	if state.tutorial.step == "Done" and state.tutorial.skipped == true then
		return "Skipped"
	end
	return state.tutorial.step
end

return Tutorial

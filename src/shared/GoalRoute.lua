--!strict
-- CM2-AUDITFIX1c (C-01, C-02, C-07): which Lot Manager tab, card and button a ladder goal leads to, and what a
-- tap on the HUD goal card does. Pure; no Roblox services. The route only opens UI; purchases stay
-- server-checked.
local GoalRoute = {}

export type Route = { tab: string, cards: { string }, button: string }

GoalRoute.Routes = table.freeze({
	ParkingTier = table.freeze({ tab = "Land", cards = table.freeze({ "Land_Parking" }), button = "Buy" }),
	LotExpansion = table.freeze({ tab = "Land", cards = table.freeze({ "Land_LotExpansion" }), button = "Buy" }),
	HqLevel = table.freeze({ tab = "Land", cards = table.freeze({ "Land_HQ" }), button = "Buy" }),
	HireStaff = table.freeze({
		tab = "Employees",
		cards = table.freeze({
			"Staff_Cashier",
			"Staff_LotWorker",
			"Staff_Netter",
			"Staff_Cashier2",
			"Staff_LotWorker2",
			"Staff_Cashier3",
			"Staff_LotManager",
		}),
		button = "Hire",
	}),
}) :: { [string]: Route }

-- The focus: highlight time (s), lookup tries and their spacing (s), scroll padding (px).
GoalRoute.Focus = table.freeze({ highlightSeconds = 4, tries = 10, tryEvery = 0.1, pad = 8 })

-- The collected ladder step after which the one-time Settings hint shows.
GoalRoute.SettingsHintStep = 3

function GoalRoute.forGoal(goal: any): Route?
	if type(goal) ~= "table" or goal.complete == true then
		return nil
	end
	return GoalRoute.Routes[goal.kind]
end

function GoalRoute.tapAction(goal: any): "Claim" | "Route" | "None" | "Quests"
	if type(goal) ~= "table" then
		return "Quests"
	end
	if goal.complete == true then
		return "Claim"
	end
	if GoalRoute.forGoal(goal) ~= nil then
		return "Route"
	end
	return "None"
end

function GoalRoute.settingsHintDue(collectedStep: unknown): boolean
	return collectedStep == GoalRoute.SettingsHintStep
end

return GoalRoute

--!strict
-- CM2-GAMEPAD: pure rules and key maps for gamepad focus and the mode bindings. No Roblox services.
local GamepadFocus = {}

-- PROVISIONAL (CM2-GAMEPAD).
GamepadFocus.ROW_PX = 8
GamepadFocus.RETICLE_PX = 10
GamepadFocus.HINT_PX = 28

GamepadFocus.Shortcuts = table.freeze({
	Bar = "DPadUp",
	Rail = "DPadLeft",
	Tiles = "DPadDown",
	Back = "ButtonB",
	Cash = "DPadRight", -- CM2-SHOPAPPEAL-b: the HUD "+", the shop on the Cash tab
})

GamepadFocus.ModeKeys = table.freeze({
	Stocking = table.freeze({
		Place = "ButtonR2",
		Rotate = "ButtonR1",
		NextSize = "ButtonY",
		Row = "ButtonL1",
		Store = "ButtonL2",
		GapDown = "DPadLeft",
		GapUp = "DPadRight",
	}),
	DecorPlace = table.freeze({ Place = "ButtonR2", Turn = "ButtonR1" }),
	BreakArea = table.freeze({ Place = "ButtonR2", Turn = "ButtonR1" }),
})

-- Keys a mode binding must never take: they belong to focus, back and the menu.
GamepadFocus.Forbidden = table.freeze({
	ButtonA = true,
	ButtonX = true,
	ButtonB = true,
	ButtonSelect = true,
	ButtonStart = true,
	DPadUp = true,
	Thumbstick1 = true,
	Thumbstick2 = true,
})

export type Candidate = { x: number, y: number, close: boolean }

-- Index of the entry control: top-left by rows of ROW_PX; close buttons only when nothing else exists.
function GamepadFocus.pickEntry(candidates: { Candidate }): number?
	local allClose = true
	for _, candidate in ipairs(candidates) do
		if not candidate.close then
			allClose = false
			break
		end
	end
	local best: number? = nil
	local bestRow = 0
	local bestX = 0
	for index, candidate in ipairs(candidates) do
		if allClose or not candidate.close then
			local row = math.floor(candidate.y / GamepadFocus.ROW_PX)
			if best == nil or row < bestRow or (row == bestRow and candidate.x < bestX) then
				best = index
				bestRow = row
				bestX = candidate.x
			end
		end
	end
	return best
end

-- Index of the window on top: highest DisplayOrder, ties by the latest shown.
function GamepadFocus.topWindow(windows: { { displayOrder: number, shownAt: number } }): number?
	local best: number? = nil
	for index, window in ipairs(windows) do
		if best == nil then
			best = index
		else
			local other = windows[best]
			if
				window.displayOrder > other.displayOrder
				or (window.displayOrder == other.displayOrder and window.shownAt > other.shownAt)
			then
				best = index
			end
		end
	end
	return best
end

export type BackState = { selected: boolean, selectedInBar: boolean, held: string? }

function GamepadFocus.backAction(state: BackState): "clearSelection" | "closeModals" | "pass"
	if state.selectedInBar then
		return "clearSelection"
	elseif state.held ~= nil then
		return "closeModals"
	elseif state.selected then
		return "clearSelection"
	end
	return "pass"
end

export type ShortcutState = {
	held: string?,
	heldLight: boolean?, -- CM2-GAMEPAD Amendment 2026-12-05: the held modal is a light panel
	selectedInLight: boolean?, -- CM2-GAMEPAD Amendment 2: the selection sits in that light panel
	selected: boolean,
	textBox: boolean,
	barShown: boolean,
	railShown: boolean,
	tilesShown: boolean,
	cashPlusShown: boolean?, -- CM2-SHOPAPPEAL-b: the HUD "+" is on screen
	modeBound: boolean?, -- CM2-SHOPAPPEAL-b: a GamepadNav.bindMode binding is active
}

function GamepadFocus.shortcutAllowed(key: string, state: ShortcutState): boolean
	if state.textBox then
		return false
	end
	if key == GamepadFocus.Shortcuts.Tiles then
		-- Amendment 2: a selection inside a light panel does not block the tiles.
		return state.tilesShown
			and (state.held == nil or state.heldLight == true)
			and (not state.selected or (state.heldLight == true and state.selectedInLight == true))
	end
	if state.selected then
		return false
	end
	if key == GamepadFocus.Shortcuts.Cash then
		-- CM2-SHOPAPPEAL-b: never while a window is held or a mode binds the pad (stocking takes DPadRight).
		return state.held == nil and state.cashPlusShown == true and state.modeBound ~= true
	end
	if key == GamepadFocus.Shortcuts.Bar then
		return state.held ~= nil and state.barShown
	elseif key == GamepadFocus.Shortcuts.Rail then
		return state.held == nil and state.railShown
	end
	return false
end

function GamepadFocus.isGamepad(preferred: string, forced: boolean?): boolean
	return forced == true or preferred == "Gamepad"
end

return GamepadFocus

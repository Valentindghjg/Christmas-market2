--!strict
-- Modal coordinator (CM2-40, CM2-UVF1): one claimed dialog at a time; the save picker is the base
-- layer, closed by any claim except the ids in OverBase.
local ModalCoordinator = {}

export type Coordinator = {
	claim: (id: string, close: () -> ()) -> (),
	release: (id: string) -> (),
	closeAll: () -> (),
	setBase: (close: (() -> ())?) -> (),
	-- CM2-49: the id of a claimed modal (any holder) and whether a base layer is open.
	held: () -> string?,
	hasBase: () -> boolean,
	-- CM2-G11: listener called after every change; returns its remover.
	onChange: (listener: () -> ()) -> () -> (),
}

-- Modal ids that open over the base layer without closing it. PROVISIONAL (CM2-S3 design).
-- JoinPad opens over the save picker; closing the pad returns to it (CM2-KID1).
ModalCoordinator.OverBase = table.freeze({ Finder = true, JoinPad = true }) :: { [string]: boolean }

-- CM2-LAYOUT5 R1: light panels. Under them the action tiles stay visible and a tap outside closes them;
-- every other modal hides the tiles and ignores outside taps.
ModalCoordinator.Light = table.freeze({
	Quests = true,
	Shop = true,
	Decor = true,
	DecorCrate = true,
	Event = true,
	Advent = true,
	Music = true,
	Radio = true,
	Team = true,
	LotManager = true,
}) :: { [string]: boolean }

-- CM2-LAYOUT5 R2: a press that moved this many pixels or more is a drag and closes nothing. PROVISIONAL.
ModalCoordinator.OutsideTapPixels = 12

export type OutsideAction = "closeModal" | "closeComputer" | "none"

-- CM2-LAYOUT5 R1: whether the action tiles may show while `held` is the claimed modal (nil: none).
function ModalCoordinator.tilesShown(held: string?): boolean
	return held == nil or ModalCoordinator.Light[held] == true
end

-- CM2-LAYOUT5 A2: whether the action tiles show. `baseHidden`: a base layer (save picker) hides them; the
-- HUD hide behind dialogs does not (light panels keep the tiles); `computerOpen`: the tray covers them.
function ModalCoordinator.actionTilesVisible(baseHidden: boolean, held: string?, computerOpen: boolean): boolean
	return not baseHidden and ModalCoordinator.tilesShown(held) and not computerOpen
end

-- CM2-LAYOUT5 A3 D1: the world's ProximityPrompts show only while no mode holds them (a key per holder).
function ModalCoordinator.promptsEnabled(holds: { [string]: boolean }): boolean
	return next(holds) == nil
end

-- CM2-LAYOUT5 R2: what an ended press does. `processed`: it began on an Active GUI; `movedPixels`: the
-- distance from its start; `tutorialActive`: a tutorial step is running.
function ModalCoordinator.outsideAction(
	held: string?,
	computerOpen: boolean,
	processed: boolean,
	movedPixels: number,
	tutorialActive: boolean
): OutsideAction
	if processed or tutorialActive or movedPixels >= ModalCoordinator.OutsideTapPixels then
		return "none"
	end
	if computerOpen then
		return "closeComputer"
	end
	-- CM2-OFFERFIX: the offer popup also closes on an outside tap (its tiles stay hidden, Offer is not Light).
	if held ~= nil and (ModalCoordinator.Light[held] or held == "Offer") then
		return "closeModal"
	end
	return "none"
end

function ModalCoordinator.new(): Coordinator
	local holders: { [string]: () -> () } = {}
	local base: (() -> ())? = nil
	local listeners: { () -> () } = {}

	local function notify()
		for _, listener in ipairs(table.clone(listeners)) do
			local ok, err = pcall(listener)
			if not ok then
				warn("[ModalCoordinator] listener failed: " .. tostring(err))
			end
		end
	end

	-- All state changes happen before any close callback runs.
	local function claim(id: string, close: () -> ())
		local toClose: { () -> () } = {}
		for otherId, otherClose in pairs(holders) do
			if otherId ~= id then
				table.insert(toClose, otherClose)
				holders[otherId] = nil
			end
		end
		holders[id] = close
		if not ModalCoordinator.OverBase[id] and base ~= nil then
			table.insert(toClose, base)
			base = nil
		end
		for _, callback in ipairs(toClose) do
			callback()
		end
		notify()
	end

	local function release(id: string)
		holders[id] = nil
		notify()
	end

	local function closeAll()
		local toClose: { () -> () } = {}
		for id, close in pairs(holders) do
			table.insert(toClose, close)
			holders[id] = nil
		end
		for _, callback in ipairs(toClose) do
			callback()
		end
		notify()
	end

	local function setBase(close: (() -> ())?)
		base = close
		notify()
	end

	local function held(): string?
		return (next(holders))
	end

	local function hasBase(): boolean
		return base ~= nil
	end

	local function onChange(listener: () -> ()): () -> ()
		table.insert(listeners, listener)
		return function()
			local index = table.find(listeners, listener)
			if index then
				table.remove(listeners, index)
			end
		end
	end

	return {
		claim = claim,
		release = release,
		closeAll = closeAll,
		setBase = setBase,
		held = held,
		hasBase = hasBase,
		onChange = onChange,
	}
end

return ModalCoordinator

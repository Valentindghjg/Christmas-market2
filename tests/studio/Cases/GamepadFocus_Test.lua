--!strict
-- CM2-GAMEPAD: the pure focus rules and key maps.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GamepadFocus = require(Shared:WaitForChild("GamepadFocus"))
	local expect = t.expect

	local function allowed(key: string, overrides: { [string]: any }?): boolean
		local state = {
			held = nil :: string?,
			selected = false,
			textBox = false,
			barShown = true,
			railShown = true,
			tilesShown = true,
		}
		for name, value in pairs(overrides or {}) do
			(state :: any)[name] = value
		end
		return GamepadFocus.shortcutAllowed(key, state)
	end

	t.test("pickEntry takes the top-left control by rows of ROW_PX", function()
		local row = GamepadFocus.ROW_PX
		local candidates = {
			{ x = 300, y = 0, close = false },
			{ x = 40, y = row + 1, close = false },
			{ x = 100, y = row - 1, close = false },
			{ x = 20, y = row - 2, close = false },
		}
		-- Rows 0: index 1 (x 300), 3 (x 100) and 4 (x 20); the lowest x of the top row wins.
		expect.equal(GamepadFocus.pickEntry(candidates), 4)
		expect.equal(
			GamepadFocus.pickEntry({ { x = 5, y = 100, close = false }, { x = 90, y = 20, close = false } }),
			2
		)
	end)

	t.test("pickEntry skips close buttons unless only they exist, and gives nil for none", function()
		local candidates = {
			{ x = 0, y = 0, close = true },
			{ x = 500, y = 400, close = false },
		}
		expect.equal(GamepadFocus.pickEntry(candidates), 2)
		expect.equal(GamepadFocus.pickEntry({ { x = 50, y = 0, close = true }, { x = 10, y = 0, close = true } }), 2)
		expect.equal(GamepadFocus.pickEntry({}), nil)
	end)

	t.test("topWindow takes the highest DisplayOrder, then the latest shown", function()
		expect.equal(
			GamepadFocus.topWindow({
				{ displayOrder = 10, shownAt = 5 },
				{ displayOrder = 20, shownAt = 1 },
				{ displayOrder = 5, shownAt = 9 },
			}),
			2
		)
		expect.equal(
			GamepadFocus.topWindow({
				{ displayOrder = 10, shownAt = 5 },
				{ displayOrder = 10, shownAt = 8 },
				{ displayOrder = 10, shownAt = 2 },
			}),
			2
		)
		expect.equal(GamepadFocus.topWindow({}), nil)
	end)

	t.test("backAction unwinds one layer", function()
		expect.equal(
			GamepadFocus.backAction({ selected = true, selectedInBar = true, held = "Stocking" }),
			"clearSelection"
		)
		expect.equal(
			GamepadFocus.backAction({ selected = true, selectedInBar = false, held = "Manager" }),
			"closeModals"
		)
		expect.equal(
			GamepadFocus.backAction({ selected = false, selectedInBar = false, held = "Stocking" }),
			"closeModals"
		)
		expect.equal(GamepadFocus.backAction({ selected = true, selectedInBar = false, held = nil }), "clearSelection")
		expect.equal(GamepadFocus.backAction({ selected = false, selectedInBar = false, held = nil }), "pass")
	end)

	t.test("shortcutAllowed gates the D-pad shortcuts", function()
		expect.equal(allowed("DPadLeft"), true)
		expect.equal(allowed("DPadDown"), true)
		expect.equal(allowed("DPadUp"), false) -- the bar needs a held modal
		expect.equal(allowed("DPadUp", { held = "Stocking" }), true)
		expect.equal(allowed("DPadUp", { held = "Stocking", barShown = false }), false)
		expect.equal(allowed("DPadLeft", { held = "Stocking" }), false)
		expect.equal(allowed("DPadDown", { held = "Manager" }), false)
		expect.equal(allowed("DPadDown", { held = "Quests", heldLight = true }), true)
		expect.equal(allowed("DPadLeft", { held = "Quests", heldLight = true }), false)
		-- Amendment 2: a selection inside the light panel does not block the tiles.
		local inLight = { held = "LotManager", heldLight = true, selected = true, selectedInLight = true }
		expect.equal(allowed("DPadDown", inLight), true)
		expect.equal(allowed("DPadDown", { held = "LotManager", heldLight = true, selected = true }), false)
		expect.equal(allowed("DPadLeft", inLight), false)
		expect.equal(allowed("DPadDown", { selected = true, selectedInLight = true }), false)
		expect.equal(allowed("DPadLeft", { railShown = false }), false)
		expect.equal(allowed("DPadDown", { tilesShown = false }), false)
		expect.equal(allowed("DPadLeft", { selected = true }), false)
		expect.equal(allowed("DPadUp", { held = "Stocking", selected = true }), false)
		expect.equal(allowed("DPadLeft", { textBox = true }), false)
		expect.equal(allowed("ButtonB"), false)
	end)

	-- CM2-SHOPAPPEAL-b: DPadRight opens the shop on Cash only from a clear state.
	t.test("cash shortcut: clear state only", function()
		expect.equal(GamepadFocus.Shortcuts.Cash, "DPadRight")
		local clear = { cashPlusShown = true, modeBound = false }
		expect.equal(allowed("DPadRight", clear), true)
		local blockers: { { [string]: any } } = {
			{ textBox = true },
			{ selected = true },
			{ held = "Shop" },
			{ held = "Quests", heldLight = true },
			{ cashPlusShown = false },
			{ modeBound = true },
		}
		for _, blocker in ipairs(blockers) do
			local state = table.clone(clear)
			for name, value in pairs(blocker) do
				state[name] = value
			end
			expect.equal(allowed("DPadRight", state), false)
		end
		expect.equal(allowed("DPadRight"), false) -- the "+" not known as shown
	end)

	t.test("ModeKeys are unique per mode and never forbidden", function()
		local count = 0
		for modeName, keys in pairs(GamepadFocus.ModeKeys) do
			local seen: { [string]: string } = {}
			for action, key in pairs(keys) do
				count += 1
				expect.falsy(GamepadFocus.Forbidden[key])
				expect.equal(seen[key], nil)
				seen[key] = action
			end
			expect.truthy(modeName ~= "")
		end
		expect.truthy(count >= 11)
		expect.equal(GamepadFocus.Shortcuts.Back, "ButtonB")
		expect.truthy(GamepadFocus.Forbidden.ButtonB)
		expect.truthy(GamepadFocus.Forbidden.DPadUp)
	end)

	t.test("ModeKeys and shortcuts name real gamepad key codes", function()
		local function validName(name: string): boolean
			if string.match(name, "^DPad[A-Z][a-z]+$") then
				return name == "DPadUp" or name == "DPadDown" or name == "DPadLeft" or name == "DPadRight"
			end
			return string.match(name, "^Button[A-Z][0-9]?$") ~= nil
		end
		local function inEnum(name: string): boolean
			-- Studio only: the headless runner has no Enum global.
			local found, value = pcall(function()
				return (Enum.KeyCode :: any)[name]
			end)
			return not found or value ~= nil
		end
		for _, keys in pairs(GamepadFocus.ModeKeys) do
			for _, key in pairs(keys) do
				expect.truthy(validName(key))
				expect.truthy(inEnum(key))
			end
		end
		for _, key in pairs(GamepadFocus.Shortcuts) do
			expect.truthy(validName(key))
		end
	end)

	t.test("isGamepad follows forced or the preferred input", function()
		expect.equal(GamepadFocus.isGamepad("Gamepad", nil), true)
		expect.equal(GamepadFocus.isGamepad("KeyboardAndMouse", true), true)
		expect.equal(GamepadFocus.isGamepad("Touch", nil), false)
		expect.equal(GamepadFocus.isGamepad("Touch", false), false)
		expect.equal(GamepadFocus.isGamepad("Gamepad", false), true)
	end)
end

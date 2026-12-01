--!strict
-- Playtest step 81 (full mode): the CM2-SPAWN join flow (docs/plans/CM2-SPAWNb.md).
-- Installed by RunPlaytest.execute right after Steps/Funnel. The step runs on the server and
-- checks server state only (no PlayerGui reads); the client UI (lot picker, save panel, join
-- pad) is checked by hand (plan "Playtest" J1-J11).
-- Step details (plan step 7 and amendment A2):
-- `81 JOIN_FLOW` in `Steps/StartFlow.lua`: 1. the player leaves its save (hook `leaveSave`). The
-- second synthetic user holds the first free lot P, so the player's `Save.Hold` of P is refused
-- (`PlotTaken`); that user releases P, the player holds it and `Save.Start` plays "Playtest A":
-- within 20 s `ActiveSaveId` is that save, `PlotId` is P and the character stands at the lot's
-- EntranceSpawn facing like it, and the Onboarding funnel logs 1 "Joined", 2 "Save chosen",
-- 3 "Plot chosen", 4 "At own lot" after `funnelReset`. 2. the hook `respawn` puts the new
-- character at the same entrance.
-- CM2-SPAWNbF: before `Save.Start` the player's character is removed (an air join has none), so
-- Start spawns one and the poll requires a new character. 3. a death (Health 0) respawns a new
-- character at the same entrance within `Players.RespawnTime + 10` s.
return function(ctx: any)
	local Players = game:GetService("Players")
	local R = ctx.R
	local S2 = ctx.S2
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local saveActAs = ctx.saveActAs
	local saveActAsOk = ctx.saveActAsOk
	local saveActOk = ctx.saveActOk
	local saveRefused = ctx.saveRefused

	local ONBOARDING_NAMES = { "Joined", "Save chosen", "Plot chosen", "At own lot" }
	local ENTRANCE_RANGE = 6
	local FACING_MIN = 0.7

	-- The Onboarding funnel calls of the player, oldest first.
	local function onboardingEntries(): { any }
		local entries = {}
		for _, entry in call("funnelLog", { userId = R.userId }) do
			if entry.funnel == "Onboarding" then
				table.insert(entries, entry)
			end
		end
		return entries
	end

	-- The character's root while it stands at the spawn, else nil.
	local function rootAt(spawn: BasePart): BasePart?
		local character = realPlayer().Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and (root.Position - spawn.Position).Magnitude <= ENTRANCE_RANGE then
			return root
		end
		return nil
	end

	addStep("81", "JOIN_FLOW", { "03" }, function()
		-- 1. Lot first, then the save. A hold left over from an earlier run is dropped.
		local u2 = S2.userId
		saveActAs(u2, "Save.Release", {})
		call("leaveSave", { userId = R.userId })
		call("funnelReset", { userId = R.userId })
		local plotId: string? = nil
		for _, row in saveActAsOk(u2, "Save.Lots", {}).plots do
			if row.free then
				plotId = row.plotId
				break
			end
		end
		check(plotId ~= nil, "no free lot")
		saveActAsOk(u2, "Save.Hold", { plotId = plotId })
		saveRefused("Save.Hold", { plotId = plotId }, "PlotTaken")
		saveActAsOk(u2, "Save.Release", {})
		saveActOk("Save.Hold", { plotId = plotId })
		-- CM2-SPAWNbF: an air join has no character, so Start spawns one through LoadCharacter.
		local before = realPlayer()
		local airCharacter = before.Character
		before.Character = nil
		if airCharacter then
			airCharacter:Destroy()
		end
		saveActOk("Save.Start", { saveId = ctx.saveA })

		local plot = plotFolder(plotId)
		local found = plot and plot:FindFirstChild("EntranceSpawn")
		check(found ~= nil and found:IsA("BasePart"), "EntranceSpawn missing on " .. tostring(plotId))
		local spawn = found :: BasePart
		local joined = poll(function()
			local current = realPlayer()
			if
				current.Character == airCharacter
				or current:GetAttribute("ActiveSaveId") ~= ctx.saveA
				or current:GetAttribute("PlotId") ~= plotId
			then
				return false
			end
			local root = rootAt(spawn)
			return root ~= nil and root.CFrame.LookVector:Dot(spawn.CFrame.LookVector) > FACING_MIN
		end, 20)
		local now = realPlayer()
		check(
			joined,
			string.format(
				"not at the entrance of %s within 20 s: ActiveSaveId %s, PlotId %s, CompanyError %s",
				tostring(plotId),
				tostring(now:GetAttribute("ActiveSaveId")),
				tostring(now:GetAttribute("PlotId")),
				tostring(now:GetAttribute("CompanyError"))
			)
		)
		local logged = poll(function()
			return #onboardingEntries() >= #ONBOARDING_NAMES
		end, 5)
		check(logged, string.format("%d onboarding steps, expected %d", #onboardingEntries(), #ONBOARDING_NAMES))
		local entries = onboardingEntries()
		for index, name in ONBOARDING_NAMES do
			local entry = entries[index]
			check(
				entry ~= nil and entry.step == index and entry.name == name,
				string.format(
					"onboarding entry %d is %s %s, expected %s",
					index,
					tostring(entry and entry.step),
					tostring(entry and entry.name),
					name
				)
			)
		end

		-- 2. A respawn lands at the same entrance.
		local oldCharacter = realPlayer().Character
		call("respawn", R.userId)
		local respawned = poll(function()
			return realPlayer().Character ~= oldCharacter and rootAt(spawn) ~= nil
		end, 10)
		check(respawned, "no new character at the entrance of " .. tostring(plotId) .. " within 10 s")

		-- 3. A death respawns at the same entrance.
		local dying = realPlayer().Character
		local humanoid = dying and dying:FindFirstChildOfClass("Humanoid")
		check(humanoid ~= nil, "no Humanoid to kill on " .. tostring(plotId));
		(humanoid :: Humanoid).Health = 0
		local revived = poll(function()
			return realPlayer().Character ~= dying and rootAt(spawn) ~= nil
		end, Players.RespawnTime + 10)
		check(revived, "no new character at the entrance of " .. tostring(plotId) .. " after a death")

		R.plotId = plotId
		return string.format("join %s, entrance spawn, respawn ok, death respawn ok", tostring(plotId))
	end)
end

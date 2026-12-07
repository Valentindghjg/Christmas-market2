--!strict
-- Playtest step 115 (full mode; smoke with only = {"115"}): hired staff come back after leaving and re-entering a save
-- (CM2-HOTFIX4, docs/plans/CM2-HOTFIX4.md "Playtest"). Installed by RunPlaytest.execute after Steps/BoostHud.
-- `115 STAFF_REENTER` (needs 02a, 03; R = the real player on "Playtest A"): (a) `setStaff` and
-- `setStaffEnergy 100` for Cashier, LotWorker and LotWorker2 of R: within 20 s all three stand on R's plot.
-- (b) Rejoin: within 20 s all three are back, the save still hires 1 of each, and after 8 s they still stand.
-- (c) Switch: "Playtest Staff" is created and played (within 3 s no staff on its plot and no record for its
-- company), then "Playtest A" again: within 20 s all three are back, still there after 8 s, 1 of each hired.
-- (d) Cleanup, also on failure: "Playtest Staff" deleted, the three roles set to 0, within 3 s no `Staff_*` on R's plot.
-- "Standing" means: `Staff_<role>` exists with Health > 0, its root at most 25 studs below and 150 studs (XZ)
-- from the plot PrimaryPart; `staffSnapshot` holds exactly the three roles for the save; the plot's Staff
-- folder holds exactly three `Staff_*` models. A failure lists per role the record state and the model.
return function(ctx: any)
	local R = ctx.R
	local addStep = ctx.addStep
	local call = ctx.call
	local check = ctx.check
	local deleteLeftover = ctx.deleteLeftover
	local findSave = ctx.findSave
	local findStaff = ctx.findStaff
	local playSave = ctx.playSave
	local plotFolder = ctx.plotFolder
	local poll = ctx.poll
	local realPlayer = ctx.realPlayer
	local rejoin = ctx.rejoin
	local saveAct = ctx.saveAct
	local saveActOk = ctx.saveActOk
	local snap = ctx.snap
	local staffSnapshot = ctx.staffSnapshot

	local ROLES = { "Cashier", "LotWorker", "LotWorker2" }
	local SAVE_STAFF = "Playtest Staff"
	local BACK_WAIT = 20
	local HOLD_WAIT = 8
	local GONE_WAIT = 3
	local MAX_DROP = 25
	local MAX_RADIUS = 150

	-- The `Staff_*` models in a plot's Staff folder.
	local function staffModels(plotId: string?): number
		local plot = plotFolder(plotId)
		local folder = plot and plot:FindFirstChild("Staff")
		local count = 0
		if folder then
			for _, child in folder:GetChildren() do
				if child:IsA("Model") and string.sub(child.Name, 1, 6) == "Staff_" then
					count += 1
				end
			end
		end
		return count
	end

	-- The staffSnapshot entries of one company.
	local function entriesOf(companyId: string): { any }
		local own = {}
		for _, entry in staffSnapshot().staff do
			if entry.companyId == companyId then
				table.insert(own, entry)
			end
		end
		return own
	end

	-- The model of one role: nil when it stands on the lot, else "missing", "dead" or "Y=<dy> d=<dxz>".
	local function modelFault(role: string, ground: BasePart?): string?
		local model = findStaff(R.plotId, role)
		if model == nil then
			return "missing"
		end
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid == nil or humanoid.Health <= 0 then
			return "dead"
		end
		local root = model:FindFirstChild("HumanoidRootPart")
		if root == nil or not root:IsA("BasePart") or ground == nil then
			return "missing"
		end
		local dy = root.Position.Y - ground.Position.Y
		local offset = root.Position - ground.Position
		local distance = Vector2.new(offset.X, offset.Z).Magnitude
		if dy < -MAX_DROP or distance > MAX_RADIUS then
			return string.format("Y=%.1f d=%.1f", dy, distance)
		end
		return nil
	end

	-- All three roles of `saveId` stand on R's plot; else (false, per-role detail).
	local function staffOk(saveId: string): (boolean, string)
		local companyId = "save:" .. saveId
		local plot = plotFolder(R.plotId)
		local ground = if plot and plot:IsA("Model") then plot.PrimaryPart else nil
		local entries = entriesOf(companyId)
		local byRole: { [string]: any } = {}
		for _, entry in entries do
			byRole[entry.role] = entry
		end
		local ok = #entries == #ROLES and staffModels(R.plotId) == #ROLES
		local parts = {}
		for _, role in ROLES do
			local entry = byRole[role]
			local fault = modelFault(role, ground)
			if entry == nil or fault ~= nil then
				ok = false
			end
			table.insert(
				parts,
				string.format(
					"%s record %s model %s",
					role,
					if entry then tostring(entry.state) else "no record",
					fault or "ok"
				)
			)
		end
		return ok,
			string.format(
				"plot %s, %d records, %d Staff_* models: %s",
				tostring(R.plotId),
				#entries,
				staffModels(R.plotId),
				table.concat(parts, "; ")
			)
	end

	local function staffBack(saveId: string, phase: string)
		local ok, detail = false, ""
		poll(function()
			ok, detail = staffOk(saveId)
			return ok
		end, BACK_WAIT)
		check(ok, string.format("%s: staff not back within %d s: %s", phase, BACK_WAIT, detail))
	end

	local function staffHold(saveId: string, phase: string)
		task.wait(HOLD_WAIT)
		local ok, detail = staffOk(saveId)
		check(ok, string.format("%s: staff gone after %d s: %s", phase, HOLD_WAIT, detail))
	end

	local function hiredOnce(phase: string)
		local hired = snap(R.userId).staff
		for _, role in ROLES do
			local count = if type(hired) == "table" then hired[role] else nil
			check(count == 1, string.format("%s: %s hired %s, expected 1", phase, role, tostring(count)))
		end
	end

	local function lostCount(): number
		local lost = staffSnapshot().lost
		return if type(lost) == "number" then lost else 0
	end

	local function reenterStep(): string
		-- (a) Hire the three roles.
		for _, role in ROLES do
			call("setStaff", { userId = R.userId, employeeId = role, count = 1 })
			call("setStaffEnergy", { userId = R.userId, employeeId = role, energy = 100 })
		end
		staffBack(ctx.saveA, "hire")
		local lost0 = lostCount()

		-- (b) Rejoin the same save.
		rejoin(R.userId)
		R.plotId = realPlayer():GetAttribute("PlotId")
		staffBack(ctx.saveA, "rejoin")
		hiredOnce("rejoin")
		staffHold(ctx.saveA, "rejoin")

		-- (c) Switch to another save and back.
		deleteLeftover(SAVE_STAFF)
		local other = saveActOk("Save.Create", { name = SAVE_STAFF }).saveId
		playSave(other)
		local otherCompany = "save:" .. other
		local empty = poll(function()
			return staffModels(R.plotId) == 0 and #entriesOf(otherCompany) == 0
		end, GONE_WAIT)
		check(
			empty,
			string.format(
				"switch: %d Staff_* models and %d records on %s within %d s, expected none",
				staffModels(R.plotId),
				#entriesOf(otherCompany),
				tostring(R.plotId),
				GONE_WAIT
			)
		)
		playSave(ctx.saveA)
		staffBack(ctx.saveA, "switch back")
		staffHold(ctx.saveA, "switch back")
		hiredOnce("switch back")

		return string.format("rejoin ok, switch ok, 3 staff back, lost +%d", lostCount() - lost0)
	end

	addStep("115", "STAFF_REENTER", { "02a", "03" }, function(): string
		local ok, result = pcall(reenterStep)
		-- (d) Cleanup, also on failure. A failure inside (c) can leave "Playtest Staff" running.
		if realPlayer():GetAttribute("ActiveSaveId") ~= ctx.saveA then
			pcall(playSave, ctx.saveA)
		end
		pcall(function()
			local entry = findSave(SAVE_STAFF)
			if entry then
				saveAct("Save.Delete", { saveId = entry.saveId, confirmName = SAVE_STAFF })
			end
		end)
		for _, role in ROLES do
			pcall(call, "setStaff", { userId = R.userId, employeeId = role, count = 0 })
		end
		local cleared = poll(function()
			return staffModels(R.plotId) == 0
		end, GONE_WAIT)
		if not ok then
			error(result, 0)
		end
		check(
			cleared,
			string.format(
				"cleanup: %d Staff_* models on %s after %d s",
				staffModels(R.plotId),
				tostring(R.plotId),
				GONE_WAIT
			)
		)
		return result
	end)
end

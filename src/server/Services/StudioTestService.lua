--!strict
-- Studio-only test hook for reproducible playtests (docs/TEST_PLAN.md section 3b).
-- main.server.lua installs it only when RunService:IsStudio() and this module exists; the
-- release build (release.project.json) leaves the file out. The hook is a BindableFunction
-- in ServerStorage, so clients cannot reach it.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local AdventCalendar = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AdventCalendar"))
local BusinessState = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BusinessState"))
local DailyRewards = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DailyRewards"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local HqFrame = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HqFrame")) -- CM2-32/33b
local NpcPath = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NpcPath"))
local Protocol = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Protocol"))
local SaveProfile = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SaveProfile"))
local ShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig"))
local Stocking = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stocking")) -- CM2-BUS
local Storm = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Storm"))
local TrafficPath = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrafficPath")) -- CM2-BUS
local EventVipClock = require(script.Parent:WaitForChild("EventVipClock")) -- CM2-EVENTVIP
local PersistenceService = require(script.Parent:WaitForChild("PersistenceService"))

local StudioTestService = {}

-- Synthetic second player for the playtest; far above real Roblox user IDs.
StudioTestService.SHADOW_USER_ID = 999999999001
-- Synthetic third player for the co-op playtest steps (CM2-S2).
StudioTestService.SHADOW_2_USER_ID = 999999999002

-- Job ID of the fake foreign server that lockSave uses to steal a save's lock.
local THIEF_JOB_ID = "studio-test-thief"
local THIEF_LOCK_SECONDS = 300
-- Job ID of the fake foreign server that placeElsewhere writes into the save-to-server map.
local ELSEWHERE_JOB_ID = "studio-test-elsewhere"
local ELSEWHERE_SECONDS = 300

local function failure(errorCode: string)
	return { ok = false, errorCode = errorCode }
end

local function success(data: any?)
	return { ok = true, data = data }
end

-- One 5-s measurement window of perfProbe and npcLoadTest (CM2-RC5FIX A1).
type Window = {
	fps: number,
	maxFrameMs: number,
	physicsMs: number,
	heartbeatMs: number,
	contacts: number,
	moving: number,
	live: number,
	staff: number,
}

-- The feature groups perfProbe may hide (CM2-RC5FIX A2).
local PERF_HIDE_GROUPS = { Greenery = true, StringLights = true, Forest = true, Shadows = true, Effects = true }

-- One Stats reading (CM2-RC5FIX A1); -1 when the read fails or is not a number.
local function stat(name: string): number
	local ok, value = pcall(function()
		return (game:GetService("Stats") :: any)[name]
	end)
	return if ok and type(value) == "number" then value else -1
end

-- Server frame-work limit per window in ms (CM2-RC5FIX Amendment 1, C1; performance skill target).
local SERVER_WORK_LIMIT_MS = 16

-- CM2-RC5FIX Amendment 1, C1 (pure): worst = max over the windows of physicsMs + heartbeatMs.
-- Returns false, worst when any reading is -1 (worst then counts the readable windows; none
-- readable gives false, 0) or worst > 16; else true, worst.
function StudioTestService.serverWorkOk(windows: { Window }): (boolean, number)
	local worst = 0
	local readable = true
	for _, window in ipairs(windows) do
		if window.physicsMs == -1 or window.heartbeatMs == -1 then
			readable = false
		else
			worst = math.max(worst, window.physicsMs + window.heartbeatMs)
		end
	end
	return readable and worst <= SERVER_WORK_LIMIT_MS, worst
end

function StudioTestService.install(context)
	local companies = context.companies
	local saveSlots = context.saveSlots
	local companyIdFor = context.companyIdFor
	local shadowUserId = StudioTestService.SHADOW_USER_ID
	local shadow2UserId = StudioTestService.SHADOW_2_USER_ID

	-- Both synthetic users act directly on the services, like a real client's requests.
	local function isShadow(userId: unknown): boolean
		return userId == shadowUserId or userId == shadow2UserId
	end

	local hook = Instance.new("BindableFunction")
	hook.Name = "StudioTestHook"

	local function realPlayer(userId: unknown): Player?
		if type(userId) ~= "number" then
			return nil
		end
		return Players:GetPlayerByUserId(userId)
	end

	local commands: { [string]: (arg: any) -> any } = {}

	-- Existing commands (moved from main.server.lua, behaviour unchanged).
	function commands.forceCustomer(arg)
		if type(arg) == "number" and arg >= 1 then
			-- The next live arrival of every loaded save gets profile `arg` and roll 0 (as
			-- npcNextArrival; CM2-SALE1: a server-wide forced roll went to whichever visit
			-- decided first).
			local ids = companies:liveCompanyIds()
			if #ids == 0 then
				return failure("NoActiveSave")
			end
			for _, id in ipairs(ids) do
				context.npc:setArrivalOverrideForTest(id, math.floor(arg))
			end
			return true
		end
		return nil
	end

	function commands.advanceClock(arg)
		if type(arg) == "number" and arg > 0 and arg <= 3600 then
			return context.advanceClock(arg)
		end
		return nil
	end

	function commands.customerOrders(arg)
		if type(arg) == "number" then
			local companyId = companyIdFor(arg)
			if companyId == nil then
				return failure("NoActiveSave")
			end
			return companies:getCustomerOrders(companyId)
		end
		return nil
	end

	function commands.pauseCustomers(arg)
		if type(arg) ~= "boolean" then
			return failure("BadArgument")
		end
		context.setCustomersPaused(arg)
		return success(arg)
	end

	-- The current pause state of the live arrival loop (CM2-LEAK22).
	function commands.customersPaused()
		return success(context.customersPaused() == true)
	end

	function commands.clock()
		return success(context.businessClock())
	end

	function commands.snapshot(arg)
		if type(arg) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local snapshot = companies:snapshotForTest(companyId)
		if snapshot == nil then
			return failure("NoSession")
		end
		return success(snapshot)
	end

	-- Clears today's likers of a shadow user's lot so a playtest can like it again (CM2-G15).
	function commands.resetLikes(arg)
		if not isShadow(arg) then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		return success(companies:resetLikesForTest(companyId))
	end

	function commands.act(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local request = {
			version = Protocol.VERSION,
			requestId = arg.requestId or ("studio_" .. HttpService:GenerateGUID(false)),
			action = arg.action,
			payload = arg.payload,
		}
		local player = realPlayer(arg.userId)
		if player then
			return context.handleBusinessAction(player, request)
		end
		if isShadow(arg.userId) then
			return companies:handle(companyId, arg.userId, request)
		end
		return failure("NoPlayer")
	end

	function commands.visit(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local ok, result = companies:visitForTest(companyId, arg.profile)
		if not ok then
			return failure(tostring(result))
		end
		return success(result)
	end

	function commands.prompt(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local player = realPlayer(arg.userId)
		if not player then
			return failure("NoPlayer")
		end
		if arg.kind ~= "carry" and arg.kind ~= "load" and arg.kind ~= "checkout" and arg.kind ~= "net" then
			return failure("BadKind")
		end
		-- The same call the ProximityPrompt Triggered handlers make.
		if arg.kind == "net" then
			-- CM2-NET1: the machine's hold (began, held ManualPushSeconds, triggered).
			context.orderCallbacks.netBegin(player)
			task.wait(GameConfig.Netting.ManualPushSeconds + 0.1)
			context.orderCallbacks.net(player)
		elseif arg.kind == "checkout" then
			-- CM2-N2: the counter prompt of the player's plot.
			-- CM2-47: an optional plotId targets another plot's counter (cross-plot exploit probe).
			local plotId = player:GetAttribute("PlotId")
			if arg.plotId ~= nil then
				if type(arg.plotId) ~= "string" then
					return failure("BadArgument")
				end
				plotId = arg.plotId
			end
			if type(plotId) ~= "string" then
				return failure("NoPlot")
			end
			-- CM2-G9d-b: an optional station (integer 1..3) names the counter.
			local station = arg.station
			if
				station ~= nil
				and (type(station) ~= "number" or station ~= math.floor(station) or station < 1 or station > 3)
			then
				return failure("BadArgument")
			end
			context.checkoutAt(player, plotId, arg.station or 1)
		else
			context.orderCallbacks[arg.kind](player, arg.number)
		end
		return success()
	end

	function commands.respawn(arg)
		local player = realPlayer(arg)
		if not player then
			return failure("NoPlayer")
		end
		player:LoadCharacter()
		return success()
	end

	-- Reloads the player's active save from the DataStore, as a rejoin would.
	function commands.rejoin(arg)
		local player = realPlayer(arg)
		if not player then
			return failure("NoPlayer")
		end
		local companyId = companyIdFor(player.UserId)
		local activeSaveId = companyId and string.match(companyId, "^save:(.+)$")
		if not activeSaveId then
			return failure("NoActiveSave")
		end
		local played, playError, data = saveSlots:play(player.UserId, activeSaveId, { reload = true })
		if not played then
			return failure(tostring(playError))
		end
		return success({ plotId = data and data.plotId })
	end

	-- The shadow plays its saves like a real player: its legacy personal record migrates
	-- into "Tree Lot 1" on the first open.
	function commands.shadowJoin()
		local profile, profileError = saveSlots:openProfile(shadowUserId)
		if not profile then
			return failure(tostring(profileError))
		end
		if #profile.saves == 0 then
			local created = saveSlots:handle(shadowUserId, {
				version = Protocol.VERSION,
				requestId = "studio_" .. HttpService:GenerateGUID(false),
				action = Protocol.SaveActions.Create,
				payload = {},
			})
			if not created.ok then
				return failure(tostring(created.errorCode))
			end
		end
		local first = saveSlots:listFor(shadowUserId)[1]
		if not first then
			return failure("NoSave")
		end
		local played, playError, data = saveSlots:play(shadowUserId, first.saveId)
		if not played then
			return failure(tostring(playError))
		end
		return success({ userId = shadowUserId, plotId = data and data.plotId })
	end

	function commands.shadowLeave()
		local unloaded, unloadError = saveSlots:leave(shadowUserId, true)
		companies:forgetUser(shadowUserId)
		if not unloaded then
			return failure("UnloadFailed:" .. tostring(unloadError))
		end
		return success()
	end

	function commands.shadow2Leave()
		local unloaded, unloadError = saveSlots:leave(shadow2UserId, true)
		companies:forgetUser(shadow2UserId)
		if not unloaded then
			return failure("UnloadFailed:" .. tostring(unloadError))
		end
		return success()
	end

	-- CM2-NET1: {userId, on}: a foreign holder takes (on) or frees the netting machine of that user's save.
	function commands.netBusy(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.on) ~= "boolean" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:netLockForTest(companyId, arg.on) then
			return failure("NoSession")
		end
		return success()
	end

	-- {employeeId, count, userId?}: userId picks that user's active save (R or S), else the shadow's (CM2-UVF8 A2).
	function commands.setStaff(arg)
		if type(arg) ~= "table" or (arg.userId ~= nil and type(arg.userId) ~= "number") then
			return failure("BadStaff")
		end
		local companyId = companyIdFor(if arg.userId ~= nil then arg.userId else shadowUserId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setStaffForTest(companyId, arg.employeeId, arg.count) then
			return failure("BadStaff")
		end
		return success()
	end

	-- CM2-G9a: sets cash, reputation, the ladder fields and the Lot Manager of a save without a
	-- purchase ({userId?, cash?, reputation?, lotExpansion?, parkingTier?, hqLevel?, lotManager?}).
	-- userId picks that user's active save (R or S), else the shadow's.
	function commands.setProgression(arg)
		if type(arg) ~= "table" or (arg.userId ~= nil and type(arg.userId) ~= "number") then
			return failure("BadProgression")
		end
		local companyId = companyIdFor(if arg.userId ~= nil then arg.userId else shadowUserId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local fields = table.clone(arg)
		fields.userId = nil
		if not companies:setProgressionForTest(companyId, fields) then
			return failure("BadProgression")
		end
		return success()
	end

	-- CM2-NET4 Amendment 3: rolls the supplier stock now ({userId} number, or nil for the shadow).
	function commands.supplierRestock(arg)
		if arg ~= nil and type(arg) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(if arg ~= nil then arg else shadowUserId)
		if companyId == nil or not companies:restockSupplierForTest(companyId) then
			return failure("NoActiveSave")
		end
		return success()
	end

	-- Visible staff (CM2-25/26).
	local staff = context.staff

	function commands.staffSnapshot()
		return success(staff:snapshot())
	end

	-- Read-only state of the given users for a hung playtest (CM2-12W amendment 1). Takes no
	-- lock and never yields. Reads companies._sessions directly: a Studio-only instrument.
	function commands.diagnose(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local plotsFolder = (function()
			local world = workspace:FindFirstChild("ChristmasMarketWorld")
			return world and world:FindFirstChild("Plots")
		end)()
		local staffEntries = staff:snapshot().staff
		local npcVisits = context.npc:snapshot().visits
		local users = {}
		for _, userId in ipairs(arg) do
			local entry: { [string]: any } = {}
			local companyId = if type(userId) == "number" then companyIdFor(userId) else nil
			if companyId ~= nil then
				local session = companies._sessions[companyId]
				if session ~= nil then
					-- CM2-HANG41: how long the section lock is held and by which thread.
					local busyFor = if session.busy and type(session.busySince) == "number"
						then os.clock() - session.busySince
						else 0
					local busyTrace = if session.busy and session.busyThread ~= nil
						then string.sub(debug.traceback(session.busyThread), 1, 600)
						else nil
					entry.session = {
						busy = session.busy,
						busyFor = busyFor,
						busyTrace = busyTrace,
						healthy = session.healthy,
						saving = session.saving,
						unloading = session.unloading,
						corrupt = session.corrupt,
						revision = session.state and session.state.revision,
					}
				end
				local plotId = context.plots:getPlot(companyId)
				-- CM2-HANG41: walking customers on this user's plot; perfProbe's load NPCs count apart.
				local live, load = 0, 0
				if plotId ~= nil then
					for _, visit in ipairs(npcVisits) do
						if visit.plotId == plotId then
							if visit.loadTest then
								load += 1
							else
								live += 1
							end
						end
					end
				end
				entry.npc = { live = live, load = load }
				local plot = if plotId ~= nil and plotsFolder ~= nil then plotsFolder:FindFirstChild(plotId) else nil
				local displayed = plot and plot:FindFirstChild("DisplayedTrees")
				local orders = plot and plot:FindFirstChild("CustomerOrders")
				entry.plot = {
					displayedTrees = if displayed then #displayed:GetChildren() else nil,
					customerOrders = if orders then #orders:GetChildren() else nil,
				}
				local own = {}
				for _, member in ipairs(staffEntries) do
					if member.companyId == companyId then
						table.insert(own, { state = member.state, job = member.job, orderNumber = member.orderNumber })
					end
				end
				entry.staff = own
			end
			users[tostring(userId)] = entry
		end
		return success({
			physicsFps = workspace:GetRealPhysicsFPS(),
			users = users,
			perfProbe = ServerStorage:GetAttribute("PerfProbeStatus"),
			paused = context.customersPaused(),
			call = ServerStorage:GetAttribute("PlaytestCall"),
		})
	end

	-- Sets one role's energy of the shadow's company: the live record and the saved value.
	-- CM2-NETSELF: userId? picks that user's active save (R or S), else the shadow's.
	function commands.setStaffEnergy(arg)
		if
			type(arg) ~= "table"
			or (arg.userId ~= nil and type(arg.userId) ~= "number")
			or type(arg.employeeId) ~= "string"
			or table.find(GameConfig.Staff.Roles, arg.employeeId) == nil
			or type(arg.energy) ~= "number"
			or arg.energy ~= math.floor(arg.energy)
			or arg.energy < 0
			or arg.energy > GameConfig.Staff.Energy.Max
		then
			return failure("BadStaff")
		end
		local companyId = companyIdFor(if arg.userId ~= nil then arg.userId else shadowUserId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local live = staff:setEnergyForTest(companyId, arg.employeeId, arg.energy)
		if not companies:setStaffEnergy(companyId, { [arg.employeeId] = arg.energy }) then
			return failure("NoSession")
		end
		return success({ live = live })
	end

	-- One Save.* request: through the remote handler for a real player, directly for the shadow.
	function commands.saveAction(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local request = {
			version = Protocol.VERSION,
			requestId = arg.requestId or ("studio_" .. HttpService:GenerateGUID(false)),
			action = arg.action,
			payload = arg.payload,
		}
		local player = realPlayer(arg.userId)
		if player then
			return context.handleSaveAction(player, request)
		end
		if isShadow(arg.userId) then
			return saveSlots:handle(arg.userId, request)
		end
		return failure("NoPlayer")
	end

	function commands.saves(arg)
		if type(arg) ~= "number" then
			return failure("BadArgument")
		end
		return success(saveSlots:listFor(arg))
	end

	function commands.flush()
		local ok, saved, failures = companies:flushDirty(true)
		return success({ ok = ok, saved = saved, failures = failures })
	end

	-- Only saves listed in that user's profile can be locked or unlocked.
	local function ownedSaveId(arg): string?
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or not SaveProfile.isSaveId(arg.saveId) then
			return nil
		end
		for _, entry in saveSlots:listFor(arg.userId) do
			if entry.saveId == arg.saveId then
				return arg.saveId
			end
		end
		return nil
	end

	local function updateSaveRecord(saveId: string, transform)
		local store = DataStoreService:GetDataStore(context.persistenceStoreName)
		local ok, err = pcall(function()
			store:UpdateAsync(PersistenceService.keyFor("save:" .. saveId), transform)
		end)
		if not ok then
			return failure("StoreError:" .. tostring(err))
		end
		return success()
	end

	-- Simulates another server holding the save's session lock.
	function commands.lockSave(arg)
		local saveId = ownedSaveId(arg)
		if not saveId then
			return failure("NotOwnSave")
		end
		return updateSaveRecord(saveId, function(previous)
			if type(previous) ~= "table" then
				return nil
			end
			previous._session = { jobId = THIEF_JOB_ID, expiresAt = os.time() + THIEF_LOCK_SECONDS }
			return previous
		end)
	end

	function commands.unlockSave(arg)
		local saveId = ownedSaveId(arg)
		if not saveId then
			return failure("NotOwnSave")
		end
		return updateSaveRecord(saveId, function(previous)
			if
				type(previous) ~= "table"
				or type(previous._session) ~= "table"
				or previous._session.jobId ~= THIEF_JOB_ID
			then
				return nil
			end
			previous._session = nil
			return previous
		end)
	end

	-- CM2-RC10-FULLFIX3: plays the save, retrying up to 5 times 1 s apart on SaveActionBusy:
	-- the client's picker lists while the player has no save (same rule as Support/Saves.lua
	-- saveActAs).
	local function playRetry(userId: number, saveId: string, options: any?): (boolean, string?)
		local played, playError = saveSlots:play(userId, saveId, options)
		local retries = 0
		while not played and playError == "SaveActionBusy" and retries < 5 do
			retries += 1
			task.wait(1)
			played, playError = saveSlots:play(userId, saveId, options)
		end
		return played, playError
	end

	-- CM2-SAVETOLERANT (Amendment 1): leaves the save (final save, lock released), edits the
	-- stored record only while it is unlocked, and always plays the save again on the previous
	-- plot. No flushDirty: the leave saves.
	local function editAndReplay(player: Player, userId: number, saveId: string, companyId: string, transform)
		local plotId = player:GetAttribute("PlotId")
		local left, leaveError = saveSlots:leave(userId)
		if not left then
			playRetry(userId, saveId)
			return failure(tostring(leaveError))
		end
		if companies:isAvailable(companyId) then
			playRetry(userId, saveId)
			return failure("SaveInUse")
		end
		local applied = false
		local result = updateSaveRecord(saveId, function(previous)
			applied = false
			if type(previous) ~= "table" or previous._session ~= nil then
				return nil
			end
			transform(previous)
			applied = true
			return previous
		end)
		local played, playError =
			playRetry(userId, saveId, if type(plotId) == "string" then { plotId = plotId } else nil)
		if not played then
			return failure(tostring(playError))
		end
		if not result.ok then
			return result
		end
		if not applied then
			return failure("NotApplied")
		end
		return success()
	end

	-- CM2-SAVETOLERANT: {userId, op}. "inject" writes ids this build does not know into the
	-- active save and plays it again (inject first drops any stored unknownHeld); "read" returns the stored unknownHeld (uncached);
	-- "clear" removes unknownHeld from the stored record and plays the save again.
	function commands.saveTolerance(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or (arg.op ~= "inject" and arg.op ~= "read" and arg.op ~= "clear")
		then
			return failure("BadArgument")
		end
		local player = realPlayer(arg.userId)
		if not player then
			return failure("NoPlayer")
		end
		local companyId = companyIdFor(player.UserId)
		local activeSaveId = companyId and string.match(companyId, "^save:(.+)$")
		if not activeSaveId then
			return failure("NoActiveSave")
		end
		if arg.op == "read" then
			local store = DataStoreService:GetDataStore(context.persistenceStoreName)
			local ok, record = pcall(function()
				local options = Instance.new("DataStoreGetOptions")
				options.UseCache = false
				return store:GetAsync(PersistenceService.keyFor("save:" .. activeSaveId), options)
			end)
			if not ok then
				return failure("StoreError:" .. tostring(record))
			end
			local held = if type(record) == "table" then record.unknownHeld else nil
			local crate = if type(record) == "table" then record.decorInventory else nil
			return success({
				held = held,
				crateHas = type(crate) == "table" and crate.StudioFutureDecor ~= nil,
				json = HttpService:JSONEncode(held),
			})
		end
		if arg.op == "inject" then
			return editAndReplay(player, arg.userId, activeSaveId, companyId, function(record)
				record.unknownHeld = nil -- a held part of an earlier failed run must not add up (FULLFIX3)
				record.decorInventory.StudioFutureDecor = 2
				table.insert(
					record.decorPlacements,
					{ id = "studio-future-1", itemId = "StudioFutureDecor", x = 0, z = 0, yaw = 0 }
				)
				record.layout.placements["studio-future-tree"] = {
					speciesId = "StudioFutureFir",
					sizeId = "Medium",
					transform = { x = 0, y = 0, z = 0, rotation = 0 },
				}
				record.pendingOrders["studio-future-order"] = {
					speciesId = "StudioFutureFir",
					sizeId = "Medium",
					quantity = 1,
					status = "Pending",
					dueAt = 0,
					createdAt = 0,
				}
				record.purchases.boosts.StudioFutureBoost = 60
			end)
		end
		return editAndReplay(player, arg.userId, activeSaveId, companyId, function(record)
			record.unknownHeld = nil
		end)
	end

	-- CM2-PARK (step 79): rewrites the shadow's first save as a schema 23 record with old parking
	-- tier 1 or 2, so its next load runs the 23 -> 24 migration. Only while the shadow is out and
	-- the stored record is a current, unlocked save; else NotWritten.
	function commands.legacyParking(arg)
		local tier = if type(arg) == "table" then arg.tier else nil
		if tier ~= 1 and tier ~= 2 then
			return failure("BadArgument")
		end
		if companyIdFor(shadowUserId) ~= nil then
			return failure("ShadowActive")
		end
		-- CM2-PARK Amendment 1: shadowLeave drops the cached profile, so reopen it (as shadowJoin).
		local profile, profileError = saveSlots:openProfile(shadowUserId)
		if not profile then
			return failure(tostring(profileError))
		end
		local first = saveSlots:listFor(shadowUserId)[1]
		if first == nil then
			return failure("NoSave")
		end
		local written = false
		local result = updateSaveRecord(first.saveId, function(previous)
			written = false
			if
				type(previous) ~= "table"
				or previous.schemaVersion ~= BusinessState.SCHEMA_VERSION
				or type(previous.progression) ~= "table"
				or previous._session ~= nil
			then
				return nil
			end
			previous.schemaVersion = 23
			previous.progression.parkingTier = tier
			written = true
			return previous
		end)
		if not result.ok then
			return result
		end
		if not written then
			return failure("NotWritten")
		end
		return success()
	end

	-- Save-to-server map (CM2-S3). Only saves listed in that user's profile.
	local locatorMap = context.locatorMap
	local locatorKey = context.locatorKey

	-- The raw map value for the save, or nil.
	function commands.locatorEntry(arg)
		local saveId = ownedSaveId(arg)
		if not saveId then
			return failure("NotOwnSave")
		end
		local ok, value = pcall(function()
			return locatorMap:GetAsync(locatorKey(saveId))
		end)
		if not ok then
			return failure("LocatorUnavailable")
		end
		return success({ entry = value })
	end

	-- Simulates another live server holding the save.
	function commands.placeElsewhere(arg)
		local saveId = ownedSaveId(arg)
		if not saveId then
			return failure("NotOwnSave")
		end
		local ok = pcall(function()
			locatorMap:SetAsync(locatorKey(saveId), {
				jobId = ELSEWHERE_JOB_ID,
				placeId = game.PlaceId,
				hostUserId = shadowUserId,
				renewedAt = os.time(),
			}, ELSEWHERE_SECONDS)
		end)
		saveSlots:forgetLocation(saveId)
		if not ok then
			return failure("LocatorUnavailable")
		end
		return success({ placed = true })
	end

	-- Removes the entry only when placeElsewhere wrote it.
	function commands.clearElsewhere(arg)
		local saveId = ownedSaveId(arg)
		if not saveId then
			return failure("NotOwnSave")
		end
		local ok, cleared = pcall(function()
			local key = locatorKey(saveId)
			local value = locatorMap:GetAsync(key)
			if type(value) ~= "table" or value.jobId ~= ELSEWHERE_JOB_ID then
				return false
			end
			locatorMap:RemoveAsync(key)
			return true
		end)
		saveSlots:forgetLocation(saveId)
		if not ok then
			return failure("LocatorUnavailable")
		end
		return success({ cleared = cleared == true })
	end

	function commands.renewLocations()
		local ok, renewed, failures = saveSlots:renewLocations()
		return success({ ok = ok, renewed = renewed, failures = failures })
	end

	-- Walking customer NPCs (CM2-N1).
	local npc = context.npc

	-- One forced walking customer (roll 0) with the given profile number.
	function commands.npcVisit(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.profile) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local ok, result = npc:spawnForTest(companyId, arg.profile)
		if not ok then
			return failure(tostring(result))
		end
		return success(result)
	end

	function commands.npcSnapshot()
		return success(npc:snapshot())
	end

	function commands.npcGiveUp(arg)
		if type(arg) ~= "string" or not npc:giveUpForTest(arg) then
			return failure("NotGivingUp")
		end
		return success()
	end

	-- Hard-removes every NPC visit at once, then sweeps and re-syncs each live company
	-- (Fix round 1, F8).
	function commands.npcReset()
		return success({ removed = npc:resetForTest() })
	end

	-- The company's next live arrival gets this profile number (Fix round 1, F8).
	function commands.npcNextArrival(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or type(arg.profile) ~= "number"
			or arg.profile ~= math.floor(arg.profile)
			or arg.profile < 1
			or arg.profile == math.huge
		then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		npc:setArrivalOverrideForTest(companyId, arg.profile)
		return success()
	end

	-- One 5-s Heartbeat window per count (CM2-RC5FIX A1): frame rate, the longest frame and the
	-- Stats readings at its end, plus the live NPC and staff counts. Returns windows, min, mean.
	local function measureWindows(count: number): ({ Window }, number, number)
		local windows: { Window } = {}
		local minFps = math.huge
		local fpsSum = 0
		for _ = 1, count do
			local frames = 0
			local maxDt = 0
			local connection = RunService.Heartbeat:Connect(function(dt)
				frames += 1
				maxDt = math.max(maxDt, dt)
			end)
			local started = os.clock()
			task.wait(5)
			connection:Disconnect()
			local fps = frames / math.max(os.clock() - started, 1e-3)
			minFps = math.min(minFps, fps)
			fpsSum += fps
			table.insert(windows, {
				fps = fps,
				maxFrameMs = maxDt * 1000,
				physicsMs = stat("PhysicsStepTimeMs"),
				heartbeatMs = stat("HeartbeatTimeMs"),
				contacts = stat("ContactsCount"),
				moving = stat("MovingPrimitivesCount"),
				live = npc:count(),
				staff = staff:count(),
			})
		end
		if count <= 0 then
			return windows, 0, 0
		end
		return windows, minFps, fpsSum / count
	end

	-- Fills every plot to its NPC budget with load NPCs (and 2 load staff per plot when withStaff),
	-- each living `seconds`. Returns the spawned customers and staff.
	local function spawnLoadAll(seconds: number, withStaff: boolean): (number, number)
		local Npc = GameConfig.Customers.Npc
		local spawned = 0
		for _, plotId in ipairs(GameConfig.PersonalPlotIds) do
			spawned += npc:spawnLoad(plotId, Npc.MaxPerPlot - npc:countOnPlot(plotId), seconds)
		end
		local staffSpawned = 0
		if withStaff then
			for _, plotId in ipairs(GameConfig.PersonalPlotIds) do
				staffSpawned += staff:spawnLoad(plotId, 2, seconds)
			end
		end
		return spawned, staffSpawned
	end

	-- Waits until no load NPC is left (at most DepartSeconds + 1).
	local function awaitLoadDeparture()
		local function loadLeft(): boolean
			for _, visit in npc:snapshot().visits do
				if visit.loadTest then
					return true
				end
			end
			return false
		end
		local deadline = os.clock() + GameConfig.Customers.Npc.DepartSeconds + 1
		while loadLeft() and os.clock() < deadline do
			task.wait(0.1)
		end
	end

	-- Fills every plot to its NPC budget with load-test NPCs, counts Heartbeat frames in 5-s
	-- windows, then removes what is left. arg.staff == true (CM2-25/26) also walks 2 load
	-- staff per plot; their snaps count in `snaps`. `serverWorstMs`/`serverOk` judge the load
	-- windows' server physics + heartbeat time (CM2-RC5FIX Amendment 1, C1).
	function commands.npcLoadTest(arg)
		local seconds = 60
		if type(arg) == "table" and type(arg.seconds) == "number" and arg.seconds == arg.seconds then
			seconds = math.clamp(math.floor(arg.seconds), 10, 120)
		end
		local withStaff = type(arg) == "table" and arg.staff == true
		local before = npc:snapshot().loadSnaps
		local staffBefore = staff:snapshot().loadSnaps
		local spawned, staffSpawned = spawnLoadAll(seconds, withStaff)
		local windowCount = math.floor(seconds / 5)
		local windows, minFps, meanFps = measureWindows(windowCount)
		local peakLive = 0
		local peakStaff = 0
		for _, window in ipairs(windows) do
			peakLive = math.max(peakLive, window.live)
			peakStaff = math.max(peakStaff, window.staff)
		end
		awaitLoadDeparture()
		local left = npc:clearLoad()
		staff:clearLoad()
		local staffSnaps = staff:snapshot().loadSnaps - staffBefore
		local serverOk, serverWorstMs = StudioTestService.serverWorkOk(windows)
		return success({
			spawned = spawned,
			peakLive = peakLive,
			windows = windowCount,
			minFps = minFps,
			meanFps = meanFps,
			serverWorstMs = serverWorstMs,
			serverOk = serverOk,
			snaps = npc:snapshot().loadSnaps - before + staffSnaps,
			left = left,
			staffSpawned = staffSpawned,
			peakStaff = peakStaff,
		})
	end

	-- CM2-RC5FIX A2: asynchronous performance probe. Hides the named feature groups, measures
	-- 2 idle windows and (with `load`) the NPC load windows, restores every hide in reverse
	-- order, and writes the JSON result to the ServerStorage attribute PerfProbeResult.
	local function validHide(value: unknown): boolean
		if value == nil then
			return true
		end
		if type(value) ~= "table" then
			return false
		end
		local list = value :: { [unknown]: unknown }
		local count = 0
		for _ in pairs(list) do
			count += 1
		end
		for index = 1, count do
			local name = list[index]
			if type(name) ~= "string" or not PERF_HIDE_GROUPS[name] then
				return false
			end
		end
		return true
	end

	-- Validates the perfProbe argument; returns valid, seconds, staff, load and the hide list.
	local function perfArgument(arg: any): (boolean, number, boolean, boolean, { string })
		if arg == nil then
			return true, 30, true, true, {}
		end
		if type(arg) ~= "table" then
			return false, 0, false, false, {}
		end
		for key in pairs(arg) do
			if key ~= "seconds" and key ~= "staff" and key ~= "load" and key ~= "hide" then
				return false, 0, false, false, {}
			end
		end
		local seconds = 30
		if arg.seconds ~= nil then
			if type(arg.seconds) ~= "number" or arg.seconds ~= arg.seconds then
				return false, 0, false, false, {}
			end
			seconds = math.clamp(math.floor(arg.seconds), 10, 120)
		end
		if arg.staff ~= nil and type(arg.staff) ~= "boolean" then
			return false, 0, false, false, {}
		end
		if arg.load ~= nil and type(arg.load) ~= "boolean" then
			return false, 0, false, false, {}
		end
		if not validHide(arg.hide) then
			return false, 0, false, false, {}
		end
		local hide: { string } = {}
		if arg.hide ~= nil then
			for _, name in ipairs(arg.hide) do
				table.insert(hide, name)
			end
		end
		return true, seconds, arg.staff ~= false, arg.load ~= false, hide
	end

	local function memoryMb(): number
		local ok, value = pcall(function()
			return game:GetService("Stats"):GetTotalMemoryUsageMb()
		end)
		return if ok and type(value) == "number" then value else -1
	end

	-- Applies one hide group; every change pushes its restore onto `restores`.
	local function applyHide(name: string, restores: { () -> () })
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		local map = world and world:FindFirstChild("Map")
		local plots = world and world:FindFirstChild("Plots")
		local Lighting = game:GetService("Lighting")
		local function detach(instance: Instance?)
			if instance == nil then
				return
			end
			local target = instance :: Instance
			local parent = target.Parent
			target.Parent = nil
			table.insert(restores, function()
				target.Parent = parent
			end)
		end
		local function setValue(instance: Instance?, property: string, value: any)
			if instance == nil then
				return
			end
			local target = instance :: any
			local saved = target[property]
			target[property] = value
			table.insert(restores, function()
				target[property] = saved
			end)
		end
		if name == "Greenery" then
			detach(map and map:FindFirstChild("Greenery"))
			if plots then
				for _, plot in ipairs(plots:GetChildren()) do
					detach(plot:FindFirstChild("LotGreenery"))
				end
			end
		elseif name == "StringLights" then
			if plots then
				local found: { Instance } = {}
				for _, descendant in ipairs(plots:GetDescendants()) do
					if descendant:IsA("Model") and descendant.Name == "StringLights" then
						table.insert(found, descendant)
					end
				end
				for _, model in ipairs(found) do
					detach(model)
				end
			end
		elseif name == "Forest" then
			detach(map and map:FindFirstChild("Forest"))
			detach(map and map:FindFirstChild("Reserve"))
		elseif name == "Shadows" then
			setValue(Lighting, "GlobalShadows", false)
		elseif name == "Effects" then
			for _, effect in ipairs({ "CM2Bloom", "CM2SunRays", "CM2ColorCorrection" }) do
				setValue(Lighting:FindFirstChild(effect), "Enabled", false)
			end
			detach(Lighting:FindFirstChild("CM2Atmosphere"))
		end
	end

	function commands.perfProbe(arg)
		local valid, seconds, withStaff, withLoad, hide = perfArgument(arg)
		if not valid then
			return failure("BadArgument")
		end
		-- CM2-HANG41: a probe fills every plot with load NPCs; never during a playtest run.
		if ServerStorage:GetAttribute("PlaytestStatus") == "running" then
			return failure("PlaytestRunning")
		end
		if ServerStorage:GetAttribute("PerfProbeStatus") == "running" then
			return failure("Busy")
		end
		ServerStorage:SetAttribute("PerfProbeStatus", "running")
		ServerStorage:SetAttribute("PerfProbeResult", "")
		task.spawn(function()
			local result: { [string]: any } = {
				hide = hide,
				load = withLoad,
				staff = withStaff,
				idle = {},
				windows = {},
				idleMinFps = 0,
				idleMeanFps = 0,
				minFps = 0,
				meanFps = 0,
				worstWindow = 0,
				spawned = 0,
				staffSpawned = 0,
				snaps = 0,
				left = 0,
				memoryStartMb = -1,
				memoryEndMb = -1,
			}
			local restores: { () -> () } = {}
			local loadActive = false
			local ok, message = pcall(function()
				for _, name in ipairs(hide) do
					applyHide(name, restores)
				end
				task.wait(3)
				result.memoryStartMb = memoryMb()
				result.idle, result.idleMinFps, result.idleMeanFps = measureWindows(2)
				if withLoad then
					local before = npc:snapshot().loadSnaps
					local staffBefore = staff:snapshot().loadSnaps
					loadActive = true
					result.spawned, result.staffSpawned = spawnLoadAll(seconds, withStaff)
					local windows, minFps, meanFps = measureWindows(math.floor(seconds / 5))
					result.windows, result.minFps, result.meanFps = windows, minFps, meanFps
					local worst = 0
					for index, window in ipairs(windows) do
						if worst == 0 or window.fps < windows[worst].fps then
							worst = index
						end
					end
					result.worstWindow = worst
					awaitLoadDeparture()
					result.left = npc:clearLoad()
					staff:clearLoad()
					loadActive = false
					result.snaps = npc:snapshot().loadSnaps - before + (staff:snapshot().loadSnaps - staffBefore)
				end
			end)
			-- On an error mid-load the load NPCs are still removed.
			if loadActive then
				pcall(function()
					npc:clearLoad()
					staff:clearLoad()
				end)
			end
			result.memoryEndMb = memoryMb()
			for index = #restores, 1, -1 do
				pcall(restores[index])
			end
			result.primitives = stat("PrimitivesCount")
			result.instances = stat("InstanceCount")
			if not ok then
				result.error = tostring(message)
			end
			local encoded, json = pcall(function()
				return HttpService:JSONEncode(result)
			end)
			ServerStorage:SetAttribute(
				"PerfProbeResult",
				if encoded then json else HttpService:JSONEncode({ error = "EncodeFailed: " .. tostring(json) })
			)
			ServerStorage:SetAttribute("PerfProbeStatus", "done")
		end)
		return success({ started = true })
	end

	-- CM2-RC5FIX A3: samples every customer route leg of each plot (at most 1 stud apart) with an
	-- NPC-sized box in the CustomerNpc collision group and lists the colliding non-avatar parts.
	local function isPersonalPlot(plotId: unknown): boolean
		return type(plotId) == "string" and table.find(GameConfig.PersonalPlotIds, plotId) ~= nil
	end

	local function holdsHumanoid(part: Instance): boolean
		local model = part:FindFirstAncestorOfClass("Model")
		while model ~= nil do
			if model:FindFirstChildOfClass("Humanoid") ~= nil then
				return true
			end
			model = model:FindFirstAncestorOfClass("Model")
		end
		return false
	end

	local function isVibe(fullName: string): boolean
		for _, marker in ipairs({ ".Greenery.", "LotGreenery", "StringLights", ".Forest.", ".Reserve." }) do
			if string.find(fullName, marker, 1, true) ~= nil then
				return true
			end
		end
		return false
	end

	-- CM2-TRAFFIC: road traffic. The services load on first use (the headless runner never calls these).
	local function trafficModules(): (any, any)
		local services = script.Parent
		return require(services:WaitForChild("TrafficService")) :: any,
			require(services:WaitForChild("WorldService")) :: any
	end

	-- CM2-TRAFFIC Amendment 4: the shipped switch, read once at install (server start).
	local shippedTraffic = GameConfig.Traffic.Enabled == true

	-- Turns road traffic on or off for this server (sets Traffic.Enabled, then TrafficService.setEnabled);
	-- `shipped` is the value the server started with.
	function commands.trafficEnable(arg)
		if type(arg) ~= "table" or type(arg.enabled) ~= "boolean" then
			return failure("BadArgument")
		end
		local traffic = trafficModules()
		GameConfig.Traffic.Enabled = arg.enabled
		local enabled = traffic.setEnabled(arg.enabled) and arg.enabled
		if not enabled then
			GameConfig.Traffic.Enabled = false
		end
		return success({ enabled = enabled, shipped = shippedTraffic })
	end

	-- "road" (customer cars from the west end) or "direct" (from just before the turn).
	function commands.trafficMode(arg)
		if type(arg) ~= "table" or (arg.mode ~= "road" and arg.mode ~= "direct") then
			return failure("BadArgument")
		end
		if GameConfig.Traffic.Enabled ~= true then
			return success({ disabled = true })
		end
		local traffic = trafficModules()
		traffic.setMode(arg.mode)
		return success({ mode = arg.mode })
	end

	function commands.trafficSnapshot()
		if GameConfig.Traffic.Enabled ~= true then
			return success({ disabled = true })
		end
		local traffic = trafficModules()
		return success({ cars = traffic.snapshot(), stats = traffic.stats() })
	end

	-- One visit car every Traffic.LoadSpawnSeconds, plots round-robin, on the plot's lowest free space
	-- (seq 900000 + n), dismissed 20 s after it parks (CM2-TRAFFIC Amendment 3); Heartbeat Hz and Stats.DataSendKbps in 5-s windows. Then up to 120 s for the cars to
	-- leave (same 20-s rule, Amendment 4), the rest is destroyed.
	local DISMISS_AFTER_SECONDS = 20
	local DRAIN_SECONDS = 120 -- Amendment 4
	function commands.trafficLoad(arg)
		local seconds = 60
		if type(arg) == "table" and type(arg.seconds) == "number" and arg.seconds == arg.seconds then
			seconds = math.clamp(math.floor(arg.seconds), 10, 120)
		end
		if GameConfig.Traffic.Enabled ~= true then
			return success({ disabled = true })
		end
		if npc:count() > 0 then
			return failure("Busy")
		end
		local traffic, world = trafficModules()
		local before = traffic.stats()
		local fallbacksBefore = before.fallbacks
		local logBefore = #(before.fallbackLog or {})
		type Entry = { car: Model, parkedAt: number?, dismissed: boolean }
		local cars: { Entry } = {}
		local spawned, n, maxMoving = 0, 0, 0
		local frames = 0
		local connection = RunService.Heartbeat:Connect(function()
			frames += 1
		end)
		local minHz, hzSum, kbpsSum, windows = math.huge, 0, 0, 0
		local started = os.clock()
		local windowStart, windowFrames = started, 0
		local nextSpawn = started
		local turn = 0
		local logAtLoadEnd: number? = nil -- CM2-BUS Amendment 1: fallbackLog length when the load loop ends
		local function service(now: number)
			for _, entry in cars do
				if not entry.dismissed and entry.car.Parent ~= nil then
					if entry.parkedAt == nil and world.visitCarParked(entry.car) then
						entry.parkedAt = now
					end
					if entry.parkedAt ~= nil and now - (entry.parkedAt :: number) >= DISMISS_AFTER_SECONDS then
						entry.dismissed = true
						world.dismissVisitCar(entry.car)
					end
				end
			end
			maxMoving = math.max(maxMoving, traffic.stats().moving)
		end
		local ok, err = pcall(function()
			while os.clock() - started < seconds do
				local now = os.clock()
				if now >= nextSpawn then
					-- Amendment 3: one car per LoadSpawnSeconds, plots round-robin; a full plot skips its turn.
					nextSpawn += GameConfig.Traffic.LoadSpawnSeconds
					turn += 1
					local plotIds = GameConfig.PersonalPlotIds
					local plotId = plotIds[(turn - 1) % #plotIds + 1]
					for space = 1, GameConfig.Customers.Npc.MaxPerPlot do
						if traffic.padFree(plotId, space) then
							n += 1
							local car = world.spawnVisitCar(plotId, 900000 + n, space)
							if car ~= nil then
								spawned += 1
								table.insert(cars, { car = car, parkedAt = nil, dismissed = false })
							end
							break
						end
					end
				end
				service(now)
				if now - windowStart >= 5 then
					local hz = (frames - windowFrames) / (now - windowStart)
					minHz = math.min(minHz, hz)
					hzSum += hz
					kbpsSum += stat("DataSendKbps")
					windows += 1
					windowStart, windowFrames = now, frames
				end
				task.wait(0.25)
			end
			logAtLoadEnd = #(traffic.stats().fallbackLog or {})
			local deadline = os.clock() + DRAIN_SECONDS
			while os.clock() < deadline do
				local alive = false
				for _, entry in cars do
					if entry.car.Parent ~= nil then
						alive = true
					end
				end
				if not alive then
					break
				end
				service(os.clock())
				task.wait(0.25)
			end
		end)
		connection:Disconnect()
		local left = 0
		for _, entry in cars do
			if entry.car.Parent ~= nil then
				left += 1
				entry.car:Destroy()
			end
		end
		if not ok then
			error(err, 0)
		end
		local after = traffic.stats()
		-- CM2-BUS Amendment 1: each entry is tagged with its stage, "load" or "drain".
		local fallbackLog = {}
		local loadEnd = logAtLoadEnd or math.huge
		for index = logBefore + 1, #(after.fallbackLog or {}) do
			local entry = table.clone(after.fallbackLog[index]) :: any
			entry.stage = if index <= loadEnd then "load" else "drain"
			table.insert(fallbackLog, entry)
		end
		return success({
			spawned = spawned,
			maxMoving = maxMoving,
			fallbacks = after.fallbacks - fallbacksBefore,
			fallbackLog = fallbackLog,
			minHz = if windows > 0 then minHz else 0,
			meanHz = if windows > 0 then hzSum / windows else 0,
			meanSendKbps = if windows > 0 then kbpsSum / windows else 0,
			left = left,
		})
	end

	-- CM2-BUS: the bus is off (traffic off or Traffic.Bus.Enabled false).
	local function busOff(): boolean
		return GameConfig.Traffic.Enabled ~= true or GameConfig.Traffic.Bus.Enabled ~= true
	end

	-- CM2-BUS: whether the bus runs, the live bus (its state and the stop it dwells at), the finished
	-- runs, the customers' bus counters and the traffic fallbacks.
	function commands.busSnapshot()
		if busOff() then
			return success({ disabled = true })
		end
		local traffic = trafficModules()
		local bus = nil
		for _, entry in traffic.snapshot() do
			if entry.kind == "Bus" then
				local stop = nil
				local world = workspace:FindFirstChild("ChristmasMarketWorld")
				local folder = world and world:FindFirstChild("Traffic")
				if folder ~= nil then
					for _, child in folder:GetChildren() do
						if child:GetAttribute("TrafficId") == entry.id then
							stop = child:GetAttribute("BusStop")
						end
					end
				end
				bus = { id = entry.id, state = entry.state, stop = stop, x = entry.x, z = entry.z }
			end
		end
		local stats = traffic.stats()
		return success({
			active = npc:busStats().active,
			bus = bus,
			runs = stats.busRuns,
			npc = npc:busStats(),
			fallbacks = stats.fallbacks,
		})
	end

	-- CM2-BUS: the player's company gets one arrival waiting for the bus; returns the stop serving it.
	function commands.busForce(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		if busOff() then
			return success({ disabled = true })
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		npc:busForceForTest(companyId)
		local _, world = trafficModules()
		local plotId = context.plots:getPlot(companyId)
		local center = if plotId ~= nil then world.plotCenter(plotId) else nil
		local stopId = nil
		if center ~= nil then
			local facing = Stocking.facing(center.Z)
			for _, stop in TrafficPath.busStops() do
				if stop.facing == facing then
					stopId = stop.id
				end
			end
		end
		return success({ companyId = companyId, stop = stopId })
	end

	function commands.npcRouteProbe(arg)
		local plotIds: { string }
		if arg == nil then
			plotIds = GameConfig.PersonalPlotIds
		elseif type(arg) == "table" and isPersonalPlot(arg.plotId) then
			plotIds = { arg.plotId }
		else
			return failure("UnknownPlot")
		end
		local world = workspace:FindFirstChild("ChristmasMarketWorld")
		local plots = world and world:FindFirstChild("Plots")
		local params = OverlapParams.new()
		params.CollisionGroup = GameConfig.Customers.Npc.CollisionGroups.Npc
		params.RespectCanCollide = true
		local samples = 0
		local vibeHits = 0
		local counts: { [string]: number } = {}
		for _, plotId in ipairs(plotIds) do
			local plot = plots and plots:FindFirstChild(plotId)
			if plot and plot:IsA("Model") and plot.PrimaryPart then
				local primary = plot.PrimaryPart :: BasePart
				local c = { x = primary.Position.X, z = primary.Position.Z }
				local top = primary.Position.Y + primary.Size.Y / 2
				local level = plot:GetAttribute("LotExpansionLevel") or 0
				local function sample(p: { x: number, z: number })
					local w = NpcPath.toWorld(c, p)
					samples += 1
					local vibe = false
					local found = workspace:GetPartBoundsInBox(
						CFrame.new(w.x, top + 2.9, w.z),
						Vector3.new(4.2, 4.6, 4.2),
						params
					)
					for _, part in ipairs(found) do
						if not holdsHumanoid(part) then
							local name = part:GetFullName()
							counts[name] = (counts[name] or 0) + 1
							if isVibe(name) then
								vibe = true
							end
						end
					end
					if vibe then
						vibeHits += 1
					end
				end
				for space = 1, 4 do
					local legs = {
						{ NpcPath.door(space), NpcPath.aisle(space) },
						{ NpcPath.aisle(space), NpcPath.queueSlot(4) },
						{ NpcPath.queueSlot(4), NpcPath.queueSlot(1) },
						{ NpcPath.queueSlot(1), NpcPath.door(space) },
					}
					for _, leg in ipairs(legs) do
						local points = { leg[1] }
						for _, waypoint in ipairs(NpcPath.route(leg[1], leg[2], level)) do
							table.insert(points, waypoint)
						end
						for index = 1, #points - 1 do
							local a, b = points[index], points[index + 1]
							local steps = math.max(1, math.ceil(NpcPath.distance(a, b) / 1.0))
							for step = 0, steps do
								local t = step / steps
								sample({ x = a.x + (b.x - a.x) * t, z = a.z + (b.z - a.z) * t })
							end
						end
					end
				end
			end
		end
		local hits = {}
		for name, count in pairs(counts) do
			table.insert(hits, { name = name, count = count, vibe = isVibe(name) })
		end
		table.sort(hits, function(a, b)
			if a.count ~= b.count then
				return a.count > b.count
			end
			return a.name < b.name
		end)
		while #hits > 20 do
			table.remove(hits)
		end
		return success({ samples = samples, vibeHits = vibeHits, hits = hits })
	end

	-- Robux shop (CM2-46a). Nothing here prompts or charges: receipts are simulated.
	local monetization = context.monetization
	local ledger = context.ledger
	local offers = context.offers -- CM2-SHOPAPPEAL-a

	-- A Shop.* request into the handler the ShopAction remote uses (offer actions: OfferService).
	local function shopHandle(userId: number, request: any): any
		if
			offers ~= nil
			and type(request) == "table"
			and (request.action == Protocol.ShopActions.OfferAsk or request.action == Protocol.ShopActions.OfferAnswer)
		then
			return offers:handle(userId, request)
		end
		return monetization:handle(userId, request)
	end

	-- CM2-SHOPAPPEAL-a: a copy of the user's offer session ({userId}), {} without one.
	function commands.offerSession(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		if offers == nil then
			return failure("NoOffers")
		end
		return success(offers:sessionForTest(arg.userId) or {})
	end

	-- CM2-SHOPAPPEAL-a: gives the user a fresh offer session ({userId}).
	function commands.offerReset(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		if offers == nil then
			return failure("NoOffers")
		end
		offers:resetForTest(arg.userId)
		return success()
	end

	-- CM2-SHOPAPPEAL-b: the session stats of the user's active save ({userId}), read only.
	local sessionStats = context.sessionStats
	function commands.sessionStats(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		local stats = if companyId ~= nil and sessionStats ~= nil then sessionStats:statsOf(companyId) else nil
		if stats == nil then
			return failure("NoActiveSave")
		end
		return success(stats)
	end

	-- CM2-SHOPAPPEAL-b: one session stats poll now (instead of waiting for the next one).
	function commands.sessionStatsPoll()
		if sessionStats ~= nil then
			sessionStats:poll()
		end
		return success(true)
	end

	-- CM2-SHOPAPPEAL-c: the purchase toast queue. The Studio grant hooks (shopReceipt, vipGrant, shopPasses)
	-- never announce; socialToastPreview is the only Studio entry, goes through the same queue and gap and
	-- grants nothing.
	local toasts = context.toasts
	function commands.socialToastState()
		if toasts == nil then
			return failure("NoToasts")
		end
		return success(toasts:stateForTest())
	end

	function commands.socialToastReset()
		if toasts == nil then
			return failure("NoToasts")
		end
		toasts:resetForTest()
		return success(true)
	end

	-- {userId, productKey}: announces the product as if granted (display only); returns the announce result.
	function commands.socialToastPreview(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local product = ShopConfig.byKey(arg.productKey)
		if product == nil then
			return failure("BadArgument")
		end
		if toasts == nil then
			return failure("NoToasts")
		end
		return success(toasts:announce(arg.userId, product))
	end

	-- One simulated developer-product receipt through the real receipt path.
	function commands.shopReceipt(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or type(arg.productKey) ~= "string"
			or type(arg.purchaseId) ~= "string"
			or (arg.robux ~= nil and type(arg.robux) ~= "number")
		then
			return failure("BadArgument")
		end
		local decision = monetization:processReceiptByKey(arg.productKey, {
			PlayerId = arg.userId,
			ProductId = 0,
			PurchaseId = arg.purchaseId,
			CurrencySpent = arg.robux or 0,
		}, { present = isShadow(arg.userId) or realPlayer(arg.userId) ~= nil })
		return success(decision)
	end

	-- CM2-VIP: VIP guest instruments. Nothing prompts or charges: the receipt is simulated.
	local vip = context.vip

	-- One VIP guest drives up on the user's lot (paid: he shops at once).
	function commands.vipSpawn(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.paid) ~= "boolean" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		local plotId = if companyId ~= nil then context.plots:getPlot(companyId) else nil
		if companyId == nil or plotId == nil then
			return failure("NoActiveSave")
		end
		local ok, visitId = context.npc:spawnVip(companyId, plotId, arg.paid)
		if not ok then
			return failure(tostring(visitId))
		end
		vip:adoptForTest(companyId, visitId, if arg.paid then "Paid" else "Offer")
		return success({ visitId = visitId })
	end

	-- One simulated VipGuest receipt through the real receipt path.
	function commands.vipGrant(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.purchaseId) ~= "string" then
			return failure("BadArgument")
		end
		local decision = monetization:processReceiptByKey(
			"VipGuest",
			{ PlayerId = arg.userId, PurchaseId = arg.purchaseId, CurrencySpent = 5 },
			{ present = true }
		)
		return success(decision)
	end

	-- The user's pending VIPs, active VIP and whether his prompt may sell.
	function commands.vipState(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		return success(vip:stateForTest(companyId))
	end

	-- Amendment 3: clears the user's pending VIPs and the VIP runtime of his company (step 102 cleanup).
	function commands.vipReset(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		companies:clearVipForTest(companyId)
		vip:resetForTest(companyId)
		return success({ pending = 0 })
	end

	-- CM2-VIPID: "off" holds the live VIP offer schedule off for the run (the real product ID makes
	-- it live); "auto" restores it. Paid VIPs from receipts are unaffected.
	function commands.vipOffers(arg)
		if type(arg) ~= "table" or (arg.mode ~= "off" and arg.mode ~= "auto") then
			return failure("BadArgument")
		end
		vip:setOffersForTest(arg.mode == "auto")
		return success({ mode = arg.mode })
	end

	-- One VIP schedule pass.
	function commands.vipTick(_arg)
		vip:tick()
		return success()
	end

	-- Sets a user's pass ownership: passes = { [passKey] = true }.
	function commands.shopPasses(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.passes) ~= "table" then
			return failure("BadArgument")
		end
		monetization:setPassesForTest(arg.userId, arg.passes)
		return success()
	end

	-- A fresh copy of the user's purchase ledger.
	function commands.shopLedger(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local record, readError = ledger:read(arg.userId)
		if record == nil then
			return failure(tostring(readError))
		end
		return success(record)
	end

	-- CM2-V2-SPT: removes one per-player unlock from the user's ledger ({userId, productKey}), re-reads
	-- the ledger and refreshes the perks and specials of his save (step 51s cleanup).
	function commands.shopUnlockReset(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.productKey) ~= "string" then
			return failure("BadArgument")
		end
		local record, clearError = ledger:clearUnlockForTest(arg.userId, arg.productKey)
		if record == nil then
			return failure(tostring(clearError))
		end
		monetization:reloadForTest(arg.userId)
		monetization:refreshPerks(companyIdFor(arg.userId))
		return success()
	end

	-- One Shop.* request for the real player, like the ShopAction remote.
	function commands.shopAction(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local player = realPlayer(arg.userId)
		if not player then
			return failure("NoPlayer")
		end
		return shopHandle(player.UserId, {
			version = Protocol.VERSION,
			requestId = "studio_" .. HttpService:GenerateGUID(false),
			action = arg.action,
			payload = arg.payload,
		})
	end

	-- CM2-47: a raw request, unchanged and possibly nil, into the real remote handler of a real
	-- player (exploit probes).
	function commands.rawAction(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or (arg.remote ~= "Business" and arg.remote ~= "Save" and arg.remote ~= "Shop")
		then
			return failure("BadArgument")
		end
		local player = realPlayer(arg.userId)
		if not player then
			return failure("NoPlayer")
		end
		if arg.remote == "Business" then
			return context.handleBusinessAction(player, arg.request)
		elseif arg.remote == "Save" then
			return context.handleSaveAction(player, arg.request)
		end
		return shopHandle(player.UserId, arg.request)
	end

	function commands.shopPrompts()
		return success(monetization:promptCountForTest())
	end

	-- Ends every live Cash Rush boost and saves at once (Amendment 1, playtest fixture).
	-- CM2-RECEIPTCAP: ticks the hard bound, so boosts over the soft cap end too.
	function commands.shopClearBoosts()
		local _, ticked = companies:tickBoostsAll(ShopConfig.BoostHardCapSeconds)
		companies:flushDirty(true)
		return success(ticked)
	end

	-- CM2-RECEIPTCAP: sets the user's Cash Rush seconds ({userId, seconds}) and saves at once.
	function commands.shopSetBoost(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or type(arg.seconds) ~= "number"
			or arg.seconds ~= math.floor(arg.seconds)
			or arg.seconds < 0
			or arg.seconds > ShopConfig.BoostHardCapSeconds
		then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		companies:setBoostForTest(companyId, arg.seconds)
		companies:flushDirty(true)
		return success({ seconds = arg.seconds })
	end

	-- CM2-RECEIPTCAP: sets the user's pending VIP guests ({userId, count}) and saves at once.
	function commands.vipSetPending(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or type(arg.count) ~= "number"
			or arg.count ~= math.floor(arg.count)
			or arg.count < 0
			or arg.count > GameConfig.VipGuest.PendingCap
		then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		companies:setVipPendingForTest(companyId, arg.count)
		companies:flushDirty(true)
		return success({ pending = arg.count })
	end

	-- Guided tutorial (CM2-49): sets the save's step ({userId, step}), not skipped.
	function commands.tutorialSet(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.step) ~= "string" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setTutorialForTest(companyId, arg.step) then
			return failure("Refused")
		end
		return success(arg.step)
	end

	-- CM2-TUTHOOK: resets the save's tutorial to the first step ({userId?}, default the first
	-- player); the TutorialStep attribute follows through the tutorial handler.
	function commands.resetTutorial(arg)
		local userId = if type(arg) == "table" then arg.userId else nil
		if userId == nil then
			local first = Players:GetPlayers()[1]
			userId = if first then first.UserId else nil
		end
		local companyId = if type(userId) == "number" then companyIdFor(userId) else nil
		local step = if companyId ~= nil then companies:resetTutorialForTest(companyId) else nil
		if step == nil then
			return { ok = false, error = "NoSession", errorCode = "NoSession" }
		end
		return { ok = true, step = step }
	end

	-- Reads ({userId}) or writes ({userId, offered}) the profile's tutorialOffered flag.
	function commands.tutorialOffer(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or (arg.offered ~= nil and type(arg.offered) ~= "boolean")
		then
			return failure("BadArgument")
		end
		local flag, flagError = saveSlots:tutorialOfferForTest(arg.userId, arg.offered)
		if flag == nil then
			return failure(tostring(flagError))
		end
		return success(flag)
	end

	-- CM2-ONB1: starts a fresh eligible funnel record for a real player ({userId}), no time steps.
	function commands.funnelReset(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local player = realPlayer(arg.userId)
		if not player then
			return failure("NoPlayer")
		end
		context.funnel:resetForTest(player)
		return success(true)
	end

	-- CM2-ONB1: the funnel calls logged for a userId ({userId}), oldest first.
	function commands.funnelLog(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		return success(context.funnel:logForTest(arg.userId))
	end

	-- CM2-SPAWN: leaves the active save of a real player ({userId}); no start runs afterwards.
	function commands.leaveSave(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local player = realPlayer(arg.userId)
		if not player then
			return failure("NoPlayer")
		end
		local left, leaveError = saveSlots:leave(arg.userId)
		if not left then
			return failure(tostring(leaveError))
		end
		return success(true)
	end

	-- Day/night (CM2-G12a): sets the save's clock ({userId, day?, elapsed}) and returns the view.
	function commands.setDay(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.elapsed) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setDayForTest(companyId, arg.day, arg.elapsed) then
			return failure("Refused")
		end
		return success(companies:dayView(companyId))
	end

	-- Lot appeal (CM2-35a): sets the save's appeal ({userId, lot}) and returns the analytics summary.
	function commands.setAppeal(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" or type(arg.lot) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setAppealForTest(companyId, arg.lot) then
			return failure("Refused")
		end
		return success(companies:analyticsForTest(companyId))
	end

	-- The save's day view ({day, elapsed, night, arrivalRate}) for a userId.
	function commands.dayView(arg)
		local companyId = if type(arg) == "number" then companyIdFor(arg) else nil
		local view = if companyId ~= nil then companies:dayView(companyId) else nil
		if view == nil then
			return failure("NoActiveSave")
		end
		return success(view)
	end

	local function isWhole(value: unknown, minimum: number, maximum: number): boolean
		return type(value) == "number"
			and value == math.floor(value)
			and (value :: number) >= minimum
			and (value :: number) <= maximum
	end

	-- Daily rewards (CM2-G11): clears ({userId, clear = true}) or sets ({userId, daysAgo 0..30,
	-- streak 1..7}) the profile's daily streak, then refreshes the player's attributes.
	function commands.dailySet(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local daily = nil
		if arg.clear ~= true then
			if not isWhole(arg.daysAgo, 0, 30) or not isWhole(arg.streak, 1, 7) then
				return failure("BadArgument")
			end
			local today = DailyRewards.dayOf(context.businessClock())
			daily = { lastDay = today - arg.daysAgo, streak = arg.streak }
		end
		if companyIdFor(arg.userId) == nil then
			return failure("NoActiveSave")
		end
		local written = saveSlots:setDailyForTest(arg.userId, daily)
		context.dailyRewards:refresh(arg.userId)
		return success(written)
	end

	-- Advent calendar (CM2-A1): overrides the calendar's time only ({at >= 0}) or clears the
	-- override ({clear = true}), then refreshes every active player's attributes.
	function commands.adventNow(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local at = nil
		if arg.clear ~= true then
			if not isWhole(arg.at, 0, 2 ^ 53) then
				return failure("BadArgument")
			end
			at = arg.at
		end
		context.advent:setNowForTest(at)
		context.advent:refreshAll(saveSlots:activeUserIds())
		return success(true)
	end

	-- Advent (CM2-ADVNEW): overrides AdventFirstDay ({day 0..24}) or clears it ({clear = true}).
	function commands.adventFirstDay(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local day = nil
		if arg.clear ~= true then
			if not isWhole(arg.day, 0, 24) then
				return failure("BadArgument")
			end
			day = arg.day
		end
		context.advent:setFirstDayForTest(day)
		context.advent:refreshAll(saveSlots:activeUserIds())
		return success(true)
	end

	-- Clears ({userId, clear = true}) or sets ({userId, opened 0..2^24-1}) this calendar year's
	-- opened doors in the profile, then refreshes the player's attributes.
	function commands.adventSet(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local advent = nil
		if arg.clear ~= true then
			if not isWhole(arg.opened, 0, 2 ^ 24 - 1) then
				return failure("BadArgument")
			end
			advent = { year = AdventCalendar.dateOf(context.advent:_now()).year, opened = arg.opened }
		end
		if companyIdFor(arg.userId) == nil then
			return failure("NoActiveSave")
		end
		local written = saveSlots:setAdventForTest(arg.userId, advent)
		context.advent:refresh(arg.userId)
		return success(written)
	end

	-- Welcome gift (CM2-ONB6): overrides the first-join time only ({at >= 0}) or clears the
	-- override ({clear = true}).
	function commands.welcomeGiftFirstJoin(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local at = nil
		if arg.clear ~= true then
			if not isWhole(arg.at, 0, 2 ^ 53) then
				return failure("BadArgument")
			end
			at = arg.at
		end
		context.welcomeGift:setFirstJoinForTest(at)
		return success(true)
	end

	-- Clears the player's welcome-gift guard ({userId}) in the profile.
	function commands.welcomeGiftClear(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local written = saveSlots:setWelcomeGiftForTest(arg.userId, nil)
		return success(written)
	end

	-- Runs one welcome-gift grant attempt ({userId}) and returns {granted, code}.
	function commands.welcomeGiftTry(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local granted, code = context.welcomeGift:tryGrant(arg.userId)
		return success({ granted = granted, code = code })
	end

	-- Community boost (CM2-COMMBOOST): overrides the group ID and membership ({groupId?,
	-- member?}; {} clears the override).
	function commands.communityGroup(arg)
		if
			type(arg) ~= "table"
			or (arg.groupId ~= nil and not isWhole(arg.groupId, 0, 2 ^ 53))
			or (arg.member ~= nil and type(arg.member) ~= "boolean")
		then
			return failure("BadArgument")
		end
		context.communityBoost:setGroupForTest(arg.groupId, arg.member)
		context.communityBoost:refreshAll(saveSlots:activeUserIds())
		return success(true)
	end

	-- Clears the player's community-boost guard ({userId}) in the profile.
	function commands.communityClear(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local written = saveSlots:setCommunityBoostForTest(arg.userId, nil)
		context.communityBoost:refresh(arg.userId)
		return success(written)
	end

	-- Starter boost (CM2-STARTERBOOST): writes the player's guard ({userId, at?}; nil clears it).
	function commands.starterBoostSet(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or (arg.at ~= nil and not isWhole(arg.at, 0, 2 ^ 53))
		then
			return failure("BadArgument")
		end
		return success(saveSlots:setStarterBoostForTest(arg.userId, arg.at))
	end

	-- Runs one starter-boost grant attempt ({userId}) and returns {granted, code}.
	function commands.starterBoostTry(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local granted, code = context.starterBoost:tryGrant(arg.userId)
		return success({ granted = granted, code = code })
	end

	-- Newcomer boost (CM2-STARTERBOOST B): writes the profile's counted seconds ({userId,
	-- seconds?}; nil clears it), resets the runtime without a flush and refreshes the x2 flag.
	function commands.newcomerSet(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or (arg.seconds ~= nil and not isWhole(arg.seconds, 0, GameConfig.NewcomerBoost.Seconds))
		then
			return failure("BadArgument")
		end
		local written = saveSlots:setNewcomerForTest(arg.userId, arg.seconds)
		context.newcomer:resetForTest(arg.userId)
		context.newcomer:refresh(arg.userId)
		return success(written)
	end

	-- The newcomer count on this server, whether the active save has the x2 and the cached
	-- profile's legacyState (Amendment 4) ({userId}).
	function commands.newcomerState(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local counted = context.newcomer._seconds[arg.userId]
		local companyId = saveSlots:activeCompanyId(arg.userId)
		return success({
			counted = if type(counted) == "number" then counted else nil,
			on = companyId ~= nil and companies:newcomerOn(companyId),
			legacy = saveSlots:legacyStateOf(arg.userId),
		})
	end

	-- Event shop (CM2-45): overrides the event clock only ({at >= 0}) or clears the override
	-- ({clear = true}), then republishes EventId and EventEndsIn.
	function commands.eventNow(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local at = nil
		if arg.clear ~= true then
			if not isWhole(arg.at, 0, 2 ^ 53) then
				return failure("BadArgument")
			end
			at = arg.at
		end
		companies:setEventNowForTest(at)
		context.publishEvent()
		return success(true)
	end

	-- CM2-SEASON2-a: forces the market season ({force = "Christmas" | "Winter"}) or returns it to the
	-- calendar ({clear = true}). Studio only; the release build has no override.
	function commands.marketSeason(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local force = nil
		if arg.clear ~= true then
			if arg.force ~= "Christmas" and arg.force ~= "Winter" then
				return failure("BadArgument")
			end
			force = arg.force
		end
		return success({ season = context.setMarketSeasonForce(force) })
	end

	-- Forgets the event purchases of a user's active save ({userId}); the decor stays.
	function commands.eventReset(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		return success(companies:clearEventPurchasesForTest(companyId))
	end

	-- CM2-DECO1 (R6): forces the decor shop gate open ({open = true}) or closed ({open = false}),
	-- or restores config + art ({clear = true}). Studio only; the release build has no override.
	function commands.decorGate(arg)
		if type(arg) ~= "table" or (arg.open ~= true and arg.open ~= false and arg.clear ~= true) then
			return failure("BadArgument")
		end
		companies:setDecorGateForTest(if arg.clear == true then nil else arg.open)
		return success(true)
	end

	-- CM2-DECO3: sets one crate count of a user's active save ({itemId, count 0..999, userId?};
	-- 0 removes the key). Studio only.
	function commands.decorCrate(arg)
		if type(arg) ~= "table" or (arg.userId ~= nil and type(arg.userId) ~= "number") then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(if arg.userId ~= nil then arg.userId else shadowUserId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setDecorCrateForTest(companyId, arg.itemId, arg.count) then
			return failure("BadArgument")
		end
		return success(true)
	end

	-- CM2-DECO3: removes every placed decor of a user's active save ({userId?}); the crate stays.
	function commands.decorClear(arg)
		if arg ~= nil and (type(arg) ~= "table" or (arg.userId ~= nil and type(arg.userId) ~= "number")) then
			return failure("BadArgument")
		end
		local userId = if type(arg) == "table" and arg.userId ~= nil then arg.userId else shadowUserId
		local companyId = companyIdFor(userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:clearDecorForTest(companyId) then
			return failure("BadArgument")
		end
		return success(true)
	end

	-- CM2-32/33b: sets the HQ frame of a user's active save without checks ({userId?, reset = true}
	-- = the default frame, or {userId?, x, z, yaw}); returns the frame now saved.
	function commands.hqPlacement(arg)
		if type(arg) ~= "table" or (arg.userId ~= nil and type(arg.userId) ~= "number") then
			return failure("BadArgument")
		end
		local spot: HqFrame.Placement? = nil
		if arg.reset == true and arg.x == nil and arg.z == nil and arg.yaw == nil then
			spot = nil
		elseif arg.reset == nil and HqFrame.isPlacement({ x = arg.x, z = arg.z, yaw = arg.yaw }) then
			spot = { x = arg.x, z = arg.z, yaw = arg.yaw }
		else
			return failure("BadArgument")
		end
		local companyId = companyIdFor(if arg.userId ~= nil then arg.userId else shadowUserId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setHqPlacementForTest(companyId, spot) then
			return failure("BadArgument")
		end
		local frame = spot or HqFrame.default()
		return { ok = true, x = frame.x, z = frame.z, yaw = frame.yaw }
	end

	-- CM2-COCOA1: forces the cocoa roll ({mode = "buy"} roll 0, "skip" roll 1, "auto" random).
	-- Studio only.
	function commands.cocoaRoll(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local rolls = { buy = 0, skip = 1 }
		if arg.mode ~= "buy" and arg.mode ~= "skip" and arg.mode ~= "auto" then
			return failure("BadArgument")
		end
		companies:setCocoaRollForTest(rolls[arg.mode])
		return success(true)
	end

	-- CM2-COCOA1: sets whether a user's active save owns the machine ({owned, userId?}); false
	-- also removes its placement. Studio only.
	function commands.cocoaOwned(arg)
		if
			type(arg) ~= "table"
			or type(arg.owned) ~= "boolean"
			or (arg.userId ~= nil and type(arg.userId) ~= "number")
		then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(if arg.userId ~= nil then arg.userId else shadowUserId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setCocoaOwnedForTest(companyId, arg.owned) then
			return failure("BadArgument")
		end
		return success(true)
	end

	-- Snowstorm (CM2-STORM): {mode} "calm" holds the storm off, "auto" clears the override, and
	-- "start", "warning" and "end" shift the storm clock (ReplicatedStorage StormTestOffset) to
	-- 0.5 s into the storm, 0.5 s into the warning and 3 s before the storm ends.
	function commands.stormNow(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local mode = arg.mode
		local config = GameConfig.Storm
		local interval = config.IntervalSeconds
		local target = nil
		if mode == "start" then
			target = 0.5
		elseif mode == "warning" then
			target = interval - config.WarningSeconds + 0.5
		elseif mode == "end" then
			target = config.DurationSeconds - 3
		elseif mode ~= "calm" and mode ~= "auto" then
			return failure("BadArgument")
		end
		if mode == "calm" then
			ReplicatedStorage:SetAttribute("StormTestCalm", true)
			ReplicatedStorage:SetAttribute("StormTestOffset", nil)
		elseif mode == "auto" then
			ReplicatedStorage:SetAttribute("StormTestCalm", nil)
			ReplicatedStorage:SetAttribute("StormTestOffset", nil)
		else
			ReplicatedStorage:SetAttribute("StormTestCalm", nil)
			local phase = workspace:GetServerTimeNow() % interval
			ReplicatedStorage:SetAttribute("StormTestOffset", ((target :: number) - phase) % interval)
		end
		local phase = Storm.phaseNow()
		return success({
			mode = mode,
			active = phase.active,
			secondsLeft = phase.secondsLeft,
			multiplier = Storm.multiplierNow(),
		})
	end

	-- VIP Night (CM2-EVENTVIP): {mode} shifts the event clock (EventVipClock test offset):
	-- "announce" 600 s before the start, "active" 1 s into the window, "ending" 5 s before its end,
	-- "clear" back to real time. The attributes are published at once.
	function commands.eventVip(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local mode = arg.mode
		local config = GameConfig.EventVip
		if mode == "announce" then
			EventVipClock.setOffsetForTest(config.StartsAt - 600 - os.time())
		elseif mode == "active" then
			EventVipClock.setOffsetForTest(config.StartsAt + 1 - os.time())
		elseif mode == "ending" then
			EventVipClock.setOffsetForTest(config.EndsAt - 5 - os.time())
		elseif mode == "clear" then
			EventVipClock.setOffsetForTest(nil)
		else
			return failure("BadArgument")
		end
		EventVipClock.publish(ReplicatedStorage)
		local phase = EventVipClock.phaseNow()
		return success({
			phase = phase.phase,
			secondsLeft = phase.secondsLeft,
			multiplier = EventVipClock.multiplierNow(),
		})
	end

	-- Overrides the group ID and membership ({groupId?, member?}; {} clears the override).
	function commands.dailyGroup(arg)
		if
			type(arg) ~= "table"
			or (arg.groupId ~= nil and not isWhole(arg.groupId, 0, 2 ^ 53))
			or (arg.member ~= nil and type(arg.member) ~= "boolean")
		then
			return failure("BadArgument")
		end
		context.dailyRewards:setGroupForTest(arg.groupId, arg.member)
		context.dailyRewards:refreshAll(saveSlots:activeUserIds())
		return success(true)
	end

	-- Quest board (CM2-G11): sets a slot's progress ({userId, slot, progress}) on the current
	-- board, or ages the board ({userId}) so the next access rotates it.
	function commands.questSet(arg)
		if
			type(arg) ~= "table"
			or type(arg.userId) ~= "number"
			or not isWhole(arg.slot, 1, 4)
			or not isWhole(arg.progress, 0, GameConfig.Quests.MaxProgress)
		then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:setQuestProgressForTest(companyId, arg.slot, arg.progress) then
			return failure("NoSession")
		end
		return success(true)
	end

	function commands.questAge(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		if not companies:ageQuestBoardForTest(companyId) then
			return failure("NoSession")
		end
		return success(true)
	end

	-- Leaderboards (CM2-G12b): collect and flush ({force}), read the boards, cache statistics.
	function commands.leaderboardCollect(arg)
		if type(arg) ~= "table" or type(arg.force) ~= "boolean" then
			return failure("BadArgument")
		end
		local written, skipped = context.collectLeaderboards(arg.force)
		return success({ written = written, skipped = skipped })
	end

	function commands.leaderboardRefresh()
		return success(context.refreshLeaderboards())
	end

	function commands.leaderboardStats()
		return success(context.leaderboards:stats())
	end

	-- CM2-35c: one sightseer for a user's active save ({userId}); returns its visit id.
	function commands.sightseerVisit(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local ok, result = npc:spawnSightseerForTest(companyId)
		if not ok then
			return failure(tostring(result))
		end
		return success(result)
	end

	-- CM2-35c: forces the decor tip roll ({mode = "tip"} roll 0, "none" roll 1, "auto" random).
	-- Studio only.
	function commands.decorTipRoll(arg)
		if type(arg) ~= "table" then
			return failure("BadArgument")
		end
		local rolls = { tip = 0, none = 1 }
		if arg.mode ~= "tip" and arg.mode ~= "none" and arg.mode ~= "auto" then
			return failure("BadArgument")
		end
		companies:setDecorTipRollForTest(rolls[arg.mode])
		return success(true)
	end

	-- CM2-35c: the decor block of a user's analytics summary ({userId}).
	function commands.decorStats(arg)
		if type(arg) ~= "table" or type(arg.userId) ~= "number" then
			return failure("BadArgument")
		end
		local companyId = companyIdFor(arg.userId)
		if companyId == nil then
			return failure("NoActiveSave")
		end
		local summary = companies:analyticsForTest(companyId)
		if type(summary) ~= "table" then
			return failure("NoActiveSave")
		end
		return success(summary.decor)
	end

	function commands.runPlaytest(arg)
		local unitTest = ServerStorage:FindFirstChild("UnitTest")
		local folder = unitTest and unitTest:FindFirstChild("Playtest")
		local runner = folder and folder:FindFirstChild("RunPlaytest")
		if not (runner and runner:IsA("ModuleScript")) then
			return "refused: RunPlaytest not found"
		end
		if ServerStorage:GetAttribute("PlaytestStatus") == "running" then
			return "refused: already running"
		end
		if ServerStorage:GetAttribute("PerfProbeStatus") == "running" then
			return "refused: perfProbe running"
		end
		-- Spawned from the hook callback (main script context) so it outlives the caller.
		task.spawn((require(runner) :: any).run, hook, arg)
		return "started"
	end

	hook.OnInvoke = function(command: string, arg: any)
		local handler = if type(command) == "string" then commands[command] else nil
		if handler == nil then
			return nil
		end
		return handler(arg)
	end
	hook.Parent = ServerStorage
	return hook
end

return StudioTestService

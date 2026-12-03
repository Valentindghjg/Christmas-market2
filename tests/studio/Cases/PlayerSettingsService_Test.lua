--!strict
-- CM2-MUSIC, CM2-G18: the Settings.SetMusicVolume / Settings.SetEffectsVolume actions and the
-- MusicVolume / EffectsVolume attributes (CM2-RADIO1: Settings.SetMusicTrack and MusicTrack) with the real
-- SaveSlotService over a fake profile store and a mutable clock. No test touches a real
-- DataStore; no test plays a save.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local SaveProfile = require(Shared:WaitForChild("SaveProfile"))
	local Services = game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Services")
	local CompanyStateService = require(Services:WaitForChild("CompanyStateService"))
	local PersistenceService = require(Services:WaitForChild("PersistenceService"))
	local PlayerSettingsService = require(Services:WaitForChild("PlayerSettingsService"))
	local PlotService = require(Services:WaitForChild("PlotService"))
	local SaveSlotService = require(Services:WaitForChild("SaveSlotService"))
	local expect = t.expect

	local USER = 42
	local OTHER = 43
	local START = 1796299200 -- 2026-12-03 12:00 UTC
	local NAN = 0 / 0

	local function deepCopy(value)
		if type(value) ~= "table" then
			return value
		end
		local copy = {}
		for key, inner in pairs(value) do
			copy[key] = deepCopy(inner)
		end
		return copy
	end

	local function fakeStore()
		local store: any = { records = {}, writes = 0 }
		function store.UpdateAsync(_, key: string, transform)
			local nextValue = transform(deepCopy(store.records[key]))
			if nextValue ~= nil then
				store.records[key] = deepCopy(nextValue)
				store.writes += 1
			end
			return deepCopy(store.records[key])
		end
		return store
	end

	local function noWait() end

	local function newSaveSlots(env, profileStore)
		local function clock(): number
			return env.now
		end
		local persistence = PersistenceService.new(fakeStore(), "job-a", clock, noWait)
		local companies = CompanyStateService.new(persistence, clock, nil, noWait)
		local counter = 0
		return SaveSlotService.new({
			profileStore = profileStore,
			persistence = persistence,
			companies = companies,
			plots = PlotService.new({ "Plot_01", "Plot_02" }),
			clock = clock,
			wait = noWait,
			newSaveId = function(userId: number): string
				counter += 1
				return string.format("%d_%016x", userId, counter)
			end,
			filterName = function(_, text: string)
				return true, text
			end,
			teleport = function()
				return true
			end,
		})
	end

	-- open = true opens USER's profile (no play).
	local function setup(open: boolean)
		local env: any = { now = START, attributes = {} }
		env.store = fakeStore()
		env.saveSlots = newSaveSlots(env, env.store)
		env.settings = PlayerSettingsService.new({
			saveSlots = env.saveSlots,
			clock = function(): number
				return env.now
			end,
			setAttribute = function(userId: number, name: string, value: any)
				env.attributes[userId] = env.attributes[userId] or {}
				env.attributes[userId][name] = value
			end,
		})
		if open then
			expect.truthy(env.saveSlots:openProfile(USER))
		end
		return env
	end

	local requestNumber = 0
	local function setRequest(payload: any)
		requestNumber += 1
		return {
			version = 1,
			requestId = string.format("music_req_%06d", requestNumber),
			action = "Settings.SetMusicVolume",
			payload = payload,
		}
	end

	local function setVolume(env, value: any, userId: number?)
		return env.settings:handle(userId or USER, setRequest({ volume = value }))
	end

	local function stored(env, userId: number?)
		return env.store.records[SaveSlotService.profileKey(userId or USER)]
	end

	local function attribute(env, userId: number?)
		local attributes = env.attributes[userId or USER]
		return if attributes then attributes.MusicVolume else nil
	end

	t.test("defaults on join", function()
		local env = setup(true)
		env.settings:onPlayerJoined(USER)
		expect.equal(attribute(env), 0.5)
		expect.truthy(stored(env))
		expect.equal(stored(env).musicVolume, nil)
	end)

	t.test("migrates an old profile", function()
		local env = setup(false)
		local old = SaveProfile.new(USER, START)
		old.legacyState = "None"
		expect.equal(old.musicVolume, nil)
		env.store.records[SaveSlotService.profileKey(USER)] = deepCopy(old)
		expect.truthy(env.saveSlots:openProfile(USER))
		env.settings:onPlayerJoined(USER)
		expect.equal(attribute(env), 0.5)
		local open, volume = env.saveSlots:musicVolumeOf(USER)
		expect.truthy(open)
		expect.equal(volume, 0.5)
		local response = setVolume(env, 0.3)
		expect.truthy(response.ok)
		expect.equal(response.data.musicVolume, 0.3)
		expect.equal(stored(env).musicVolume, 0.3)
		expect.equal(stored(env).profileVersion, SaveProfile.VERSION)
	end)

	t.test("clamps and rounds", function()
		local env = setup(true)
		for _, case in { { 1.7, 1 }, { -0.2, 0 }, { 0.333, 0.33 } } do
			local response = setVolume(env, case[1])
			expect.truthy(response.ok)
			expect.equal(response.revision, nil)
			expect.equal(response.data.musicVolume, case[2])
			expect.equal(stored(env).musicVolume, case[2])
			expect.equal(attribute(env), case[2])
		end
	end)

	t.test("rejects wrong types without a write", function()
		local env = setup(true)
		local writes = env.store.writes
		for _, bad in { "loud", NAN, math.huge } :: { any } do
			local response = setVolume(env, bad)
			expect.falsy(response.ok)
			expect.equal(response.errorCode, "InvalidVolume")
		end
		local extra = env.settings:handle(USER, setRequest({ volume = 0.5, x = 1 }))
		expect.falsy(extra.ok)
		expect.equal(extra.errorCode, "UnexpectedField")
		expect.equal(env.store.writes, writes)
		expect.equal(attribute(env), nil)
	end)

	t.test("rate limits", function()
		local env = setup(true)
		expect.truthy(env.saveSlots:openProfile(OTHER))
		for index = 1, 6 do
			local response = setVolume(env, index / 10)
			expect.truthy(response.ok)
		end
		local limited = setVolume(env, 0.9)
		expect.falsy(limited.ok)
		expect.equal(limited.errorCode, "RateLimited")
		expect.truthy(setVolume(env, 0.9, OTHER).ok)
		env.now += 31
		expect.truthy(setVolume(env, 0.9).ok)
		expect.equal(stored(env).musicVolume, 0.9)
	end)

	t.test("round trip", function()
		local env = setup(true)
		expect.truthy(setVolume(env, 0.2).ok)
		env.saveSlots:closeProfile(USER)
		expect.truthy(env.saveSlots:openProfile(USER))
		local open, volume = env.saveSlots:musicVolumeOf(USER)
		expect.truthy(open)
		expect.equal(volume, 0.2)
		local second = newSaveSlots(env, env.store)
		expect.truthy(second:openProfile(USER))
		local secondOpen, secondVolume = second:musicVolumeOf(USER)
		expect.truthy(secondOpen)
		expect.equal(secondVolume, 0.2)
		local writes = env.store.writes
		local again = setVolume(env, 0.2)
		expect.truthy(again.ok)
		expect.equal(again.data.musicVolume, 0.2)
		expect.equal(env.store.writes, writes)
	end)

	t.test("needs an open profile", function()
		local env = setup(false)
		local response = setVolume(env, 0.4)
		expect.falsy(response.ok)
		expect.equal(response.errorCode, "ProfileUnavailable")
		expect.equal(env.store.writes, 0)
		expect.equal(stored(env), nil)
		local open, volume = env.saveSlots:musicVolumeOf(USER)
		expect.falsy(open)
		expect.equal(volume, 0.5)
		env.settings:onPlayerJoined(USER)
		expect.equal(attribute(env), nil)
	end)

	-- CM2-G18: the effects volume ---------------------------------------------------------------

	local function effectsRequest(payload: any)
		requestNumber += 1
		return {
			version = 1,
			requestId = string.format("effects_req_%06d", requestNumber),
			action = "Settings.SetEffectsVolume",
			payload = payload,
		}
	end

	local function setEffects(env, value: any, userId: number?)
		return env.settings:handle(userId or USER, effectsRequest({ volume = value }))
	end

	local function effectsAttribute(env, userId: number?)
		local attributes = env.attributes[userId or USER]
		return if attributes then attributes.EffectsVolume else nil
	end

	t.test("defaults effects on join", function()
		local env = setup(true)
		env.settings:onPlayerJoined(USER)
		expect.equal(effectsAttribute(env), 1)
		expect.equal(attribute(env), 0.5)
		expect.equal(stored(env).effectsVolume, nil)
	end)

	t.test("migrates a v1 profile to the effects default", function()
		local env = setup(false)
		local old: any = SaveProfile.new(USER, START)
		old.legacyState = "None"
		old.profileVersion = 1
		expect.equal(#old.saves, 0)
		expect.equal(old.effectsVolume, nil)
		env.store.records[SaveSlotService.profileKey(USER)] = deepCopy(old)
		expect.truthy(env.saveSlots:openProfile(USER))
		local open, volume = env.saveSlots:effectsVolumeOf(USER)
		expect.truthy(open)
		expect.equal(volume, 1)
		local response = setEffects(env, 0.4)
		expect.truthy(response.ok)
		expect.equal(response.data.effectsVolume, 0.4)
		expect.equal(stored(env).effectsVolume, 0.4)
		expect.equal(stored(env).profileVersion, 2)
		expect.equal(stored(env).musicVolume, nil)
	end)

	t.test("keeps music and effects separate", function()
		local env = setup(true)
		local musicResponse = setVolume(env, 0.3)
		local effectsResponse = setEffects(env, 0.7)
		expect.truthy(musicResponse.ok)
		expect.truthy(effectsResponse.ok)
		expect.equal(musicResponse.data.musicVolume, 0.3)
		expect.equal(musicResponse.data.effectsVolume, nil)
		expect.equal(effectsResponse.data.effectsVolume, 0.7)
		expect.equal(effectsResponse.data.musicVolume, nil)
		expect.equal(stored(env).musicVolume, 0.3)
		expect.equal(stored(env).effectsVolume, 0.7)
		expect.equal(attribute(env), 0.3)
		expect.equal(effectsAttribute(env), 0.7)
	end)

	t.test("clamps and rejects effects volumes", function()
		local env = setup(true)
		for _, case in { { 1.7, 1 }, { -0.2, 0 }, { 0.333, 0.33 } } do
			local response = setEffects(env, case[1])
			expect.truthy(response.ok)
			expect.equal(response.data.effectsVolume, case[2])
			expect.equal(stored(env).effectsVolume, case[2])
			expect.equal(effectsAttribute(env), case[2])
		end
		local writes = env.store.writes
		for _, bad in { "loud", NAN, math.huge } :: { any } do
			local response = setEffects(env, bad)
			expect.falsy(response.ok)
			expect.equal(response.errorCode, "InvalidVolume")
		end
		local extra = env.settings:handle(USER, effectsRequest({ volume = 0.5, x = 1 }))
		expect.falsy(extra.ok)
		expect.equal(extra.errorCode, "UnexpectedField")
		expect.equal(env.store.writes, writes)
	end)

	t.test("rate limits effects in its own bucket", function()
		local env = setup(true)
		for index = 1, 6 do
			local response = setEffects(env, if index % 2 == 1 then 0.1 else 0.2)
			expect.truthy(response.ok)
		end
		local limited = setEffects(env, 0.3)
		expect.falsy(limited.ok)
		expect.equal(limited.errorCode, "RateLimited")
		expect.truthy(setVolume(env, 0.4).ok)
		env.now += 31
		expect.truthy(setEffects(env, 0.3).ok)
	end)

	t.test("round trips the effects volume", function()
		local env = setup(true)
		expect.truthy(setEffects(env, 0.2).ok)
		env.saveSlots:closeProfile(USER)
		local second = newSaveSlots(env, env.store)
		expect.truthy(second:openProfile(USER))
		local secondEnv: any = { now = env.now, attributes = {} }
		local secondSettings = PlayerSettingsService.new({
			saveSlots = second,
			clock = function(): number
				return secondEnv.now
			end,
			setAttribute = function(userId: number, name: string, value: any)
				secondEnv.attributes[userId] = secondEnv.attributes[userId] or {}
				secondEnv.attributes[userId][name] = value
			end,
		})
		secondSettings:onPlayerJoined(USER)
		expect.equal(effectsAttribute(secondEnv), 0.2)
		local writes = env.store.writes
		local again = secondSettings:handle(USER, effectsRequest({ volume = 0.2 }))
		expect.truthy(again.ok)
		expect.equal(again.data.effectsVolume, 0.2)
		expect.equal(env.store.writes, writes)

		local closed = setup(false)
		local response = setEffects(closed, 0.4)
		expect.falsy(response.ok)
		expect.equal(response.errorCode, "ProfileUnavailable")
		expect.equal(closed.store.writes, 0)
	end)

	-- CM2-RADIO1: the radio track ----------------------------------------------------------------

	local function trackRequest(payload: any)
		requestNumber += 1
		return {
			version = 1,
			requestId = string.format("track_req_%06d", requestNumber),
			action = "Settings.SetMusicTrack",
			payload = payload,
		}
	end

	local function setTrack(env, value: any, userId: number?)
		return env.settings:handle(userId or USER, trackRequest({ track = value }))
	end

	local function trackAttribute(env, userId: number?)
		local attributes = env.attributes[userId or USER]
		return if attributes then attributes.MusicTrack else nil
	end

	t.test("keeps the rotation on join", function()
		local env = setup(true)
		env.settings:onPlayerJoined(USER)
		expect.equal(trackAttribute(env), nil)
		expect.equal(stored(env).musicTrack, nil)
		expect.equal(attribute(env), 0.5)
	end)

	t.test("stores each radio choice", function()
		local env = setup(true)
		expect.truthy(setVolume(env, 0.3).ok)
		for track = 0, 4 do
			local response = setTrack(env, track)
			expect.truthy(response.ok)
			expect.equal(response.data.musicTrack, track)
			expect.equal(trackAttribute(env), track)
			expect.equal(stored(env).musicTrack, track)
			expect.equal(stored(env).musicVolume, 0.3)
		end
	end)

	t.test("rejects bad tracks without a write", function()
		local env = setup(true)
		expect.truthy(setTrack(env, 2).ok)
		local writes = env.store.writes
		for _, bad in { 5, -1, 1.5, "1", NAN } :: { any } do
			local response = setTrack(env, bad)
			expect.falsy(response.ok)
			expect.equal(response.errorCode, "InvalidTrack")
		end
		local extra = env.settings:handle(USER, trackRequest({ track = 1, x = 1 }))
		expect.falsy(extra.ok)
		expect.equal(extra.errorCode, "UnexpectedField")
		expect.equal(env.store.writes, writes)
		expect.equal(stored(env).musicTrack, 2)
		expect.equal(trackAttribute(env), 2)
	end)

	t.test("shares the music-volume bucket", function()
		local env = setup(true)
		for index = 1, GameConfig.Music.SetLimit.limit do
			expect.truthy(setVolume(env, index / 10).ok)
		end
		local limited = setTrack(env, 1)
		expect.falsy(limited.ok)
		expect.equal(limited.errorCode, "RateLimited")
		expect.equal(stored(env).musicTrack, nil)
		expect.truthy(setEffects(env, 0.4).ok)
	end)

	t.test("round trips the radio choice", function()
		local env = setup(true)
		expect.truthy(setTrack(env, 3).ok)
		env.saveSlots:closeProfile(USER)
		local second = newSaveSlots(env, env.store)
		expect.truthy(second:openProfile(USER))
		local open, track = second:musicTrackOf(USER)
		expect.truthy(open)
		expect.equal(track, 3)
		local secondEnv: any = { now = env.now, attributes = {} }
		local secondSettings = PlayerSettingsService.new({
			saveSlots = second,
			clock = function(): number
				return secondEnv.now
			end,
			setAttribute = function(userId: number, name: string, value: any)
				secondEnv.attributes[userId] = secondEnv.attributes[userId] or {}
				secondEnv.attributes[userId][name] = value
			end,
		})
		secondSettings:onPlayerJoined(USER)
		expect.equal(trackAttribute(secondEnv), 3)
	end)

	t.test("keeps other players' choices", function()
		local env = setup(true)
		expect.truthy(env.saveSlots:openProfile(OTHER))
		env.settings:onPlayerJoined(USER)
		env.settings:onPlayerJoined(OTHER)
		expect.truthy(setTrack(env, 3).ok)
		expect.equal(trackAttribute(env, OTHER), nil)
		local open, track = env.saveSlots:musicTrackOf(OTHER)
		expect.truthy(open)
		expect.equal(track, nil)
		expect.equal(stored(env, OTHER).musicTrack, nil)
	end)

	t.test("loads an old profile without a track", function()
		local env = setup(false)
		local old: any = SaveProfile.new(USER, START)
		old.legacyState = "None"
		old.profileVersion = 1
		expect.equal(old.musicTrack, nil)
		env.store.records[SaveSlotService.profileKey(USER)] = deepCopy(old)
		expect.truthy(env.saveSlots:openProfile(USER))
		local open, track = env.saveSlots:musicTrackOf(USER)
		expect.truthy(open)
		expect.equal(track, nil)
		local response = setTrack(env, 0)
		expect.truthy(response.ok)
		expect.equal(response.data.musicTrack, 0)
		expect.equal(stored(env).musicTrack, 0)
	end)
end

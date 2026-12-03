# CM2-RADIO1 — HQ radio picks the music (4 tracks or Off, per player, saved)

Written by `planner-high`; implemented by `implementer-opus`; pipeline `cm2-task`.
Rule: everything below is decided. If something is missing, the implementer stops and reports; it never chooses.

## Goal
At the radio beside the HQ computer a player (owner or teammate) picks Jolly, Calm, Dreamy, Merry or Off; only they hear it, and the choice survives a rejoin.

## Source of truth
- DECISION_LOG 2026-11-30 "HQ radio picks the music", rulings (1)-(6).
- DECISION_LOG 2026-12-01 "HQ art upgrade", ruling (5): RADIO2 merged into HQART1..4; every HQ tier's art has a radio on a shelf at the `Radio` attachment, so **no placeholder Part** is built.
- Backlog `docs/BACKLOG_LATER.md` CM2-RADIO1 Accept (a)-(e).
- `docs/AUDIO.md`: the 4 tracks are approved and verified (owner 2026-11-28). **No new audio ID**; no owner decision open.

## Implementer tier
Tier: L. Reason: new persisted profile field, new remote action with validation and a shared rate-limit bucket.

## Skill checks
- (networking/security) Payload exactly `{ track }`; integer check first (NaN, inf, fraction, string rejected), then range; a rejected request writes nothing; rate limit does not replace validation.
- (data) Optional field, nil = old behaviour, no VERSION bump; valid range is the literal 4, never `#TrackIds`, so a config change never invalidates a stored profile; write via `_updateProfile` (UpdateAsync), none when unchanged.
- (gui) Phone first: 5 buttons at least `UiTheme.MinTouch` tall in the smallest phone width; UI shows server state (lit = attribute `MusicTrack`); built once, open/close creates no instances.
- (input) Radio prompt key R / ButtonY, so it never hides the computer prompt (E, `OnePerButton`).
- (localization) Keys in `Localization.lua`, en + de, labels at most 3 words.

## Files
Changed: `src/shared/{GameConfig,MusicSettings,SaveProfile,Protocol,UiTheme,Localization}.lua`, `src/server/Services/{SaveSlotService,PlayerSettingsService,WorldService}.lua`, `src/server/main.server.lua`, `src/client/{Music,WorldLabels}.client.lua`, tests below, `docs/AUDIO.md`. New: `src/client/Radio.client.lua`.

## Data and config
- Profile field `musicTrack` (player profile, not a save slot): nil = today's rotation of all loaded tracks, no button lit; 0 = Off; 1-4 = that `TrackIds` index looped. `SaveProfile.VERSION` stays 2; save schema 28 unchanged. Older builds ignore the field (no whitelist).
- `GameConfig.Music` additions (PROVISIONAL except the track order, which is OWNER DECIDED):
```lua
-- CM2-RADIO1: picker order; track = TrackIds index, 0 = Off. Icons: existing UiKit icon names.
RadioChoices = {
	{ track = 1, labelKey = "radioJolly", icon = "music" },
	{ track = 2, labelKey = "radioCalm", icon = "tree" },
	{ track = 3, labelKey = "radioDreamy", icon = "night" },
	{ track = 4, labelKey = "radioMerry", icon = "gift" },
	{ track = 0, labelKey = "radioOff", icon = "close" },
} :: { { track: number, labelKey: string, icon: string } },
SwitchFadeSeconds = 1, -- fade-out when the player picks another choice
```
- Icon deviation (minor UI): ruling (1) wants bells, snowflake, moon, gift, crossed speaker; only moon (`night`) and `gift` exist, so `music`, `tree`, `close` stand in. Follow-up (not filed here): 3 own icons, then swap the names.

## Steps
1. **MusicSettings.lua** (add, pure):
   - `MusicSettings.RADIO_SLOTS = 4` (literal; comment: save validity, never derived from config).
   - `MusicSettings.isValidTrack(value: unknown): boolean`: true for nil; else `type == "number"`, `value == value`, `value == math.floor(value)`, `0 <= value <= RADIO_SLOTS`.
   - `MusicSettings.normalizeTrack(raw: unknown): (number?, string?)`: `raw ~= nil and isValidTrack(raw)` → `raw, nil`, else `nil, "InvalidTrack"`.
   - `MusicSettings.trackOf(profile): number?`: `profile.musicTrack` when `profile` is a table and the field is a number, else nil.
2. **SaveProfile.validate**, after the `effectsVolume` check: `-- CM2-RADIO1: nil = rotation` / `if not MusicSettings.isValidTrack(profile.musicTrack) then return false end`.
3. **Protocol.lua**: `Actions.SettingsSetMusicTrack = "Settings.SetMusicTrack"` and `[Protocol.Actions.SettingsSetMusicTrack] = true,` in the set beside `SettingsSetEffectsVolume` (line ~87). Require `MusicSettings` (`require(script.Parent.MusicSettings)`, no cycle). New branch after the volume branch: `hasOnlyKeys(payload, { track = true })` else `"UnexpectedField"`; `MusicSettings.normalizeTrack(payload.track)` nil → `"InvalidTrack"`; else `true, nil`.
4. **SaveSlotService.lua**, in the "Player settings" block:
   - `SaveSlotService:musicTrackOf(userId: number): (boolean, number?)`: no cached profile → `false, nil`; else `true, MusicSettings.trackOf(cached)`.
   - `SaveSlotService:setMusicTrack(userId: number, track: number): (number?, string?)`: `setVolumeField(self, userId, "musicTrack", track)` (reuse unchanged; update its comment to "a normalized setting"); error → `nil, err`; else `MusicSettings.trackOf(updated), nil`.
5. **PlayerSettingsService.lua**:
   - Each `CHANNELS` entry gets `payloadKey`, `normalize`, `bucket`. Volumes: `payloadKey = "volume"`, `normalize = MusicSettings.normalize`, `bucket` = their own action. New entry:
     `[Protocol.Actions.SettingsSetMusicTrack] = { setter = "setMusicTrack", attribute = "MusicTrack", field = "musicTrack", label = "music track", payloadKey = "track", normalize = MusicSettings.normalizeTrack, bucket = Protocol.Actions.SettingsSetMusicVolume }`. Change the volume labels to `"music volume"` / `"effects volume"`.
   - `handle`: `Protocol.allowRequest(self._limiter, userId, channel.bucket, self._clock())`; then `local value, valueError = channel.normalize(request.payload[channel.payloadKey])`; `value == nil` → `failure(valueError or "InvalidRequest")` (defensive, before `_busy`); warn text `"[ChristmasMarket2] %s failed for %d: %s"` with `channel.label`. Rest unchanged.
   - `refresh`: also `local _, track = self._saveSlots:musicTrackOf(userId)` and `self._setAttribute(userId, "MusicTrack", track)` (nil clears the attribute).
6. **main.server.lua** (~line 1627): add `or request.action == Protocol.Actions.SettingsSetMusicTrack` to the settings routing condition. No reach check: the setting is the player's own cosmetic choice (ruling 2); the prompt gate is UI only.
7. **WorldService.lua**: `local function addRadio(plot: Model, model: Model)` below `addComputer`, called in `buildHQ` right after `addComputer(plot, model)`.
   - Anchor: first descendant with `IsA("Attachment") and Name == "Radio"` (loop over `model:GetDescendants()`; mesh parts may share the name). Position = its `WorldPosition`; without one (Primitive HQ only) = `model:GetPivot().Position + Vector3.new(0, 3, 0) + model:GetPivot().RightVector * 2`.
   - Spot: `part(model, "RadioSpot", Vector3.new(1, 1, 1), at, paletteColor("SnowWhite"), Enum.Material.SmoothPlastic)`, `CFrame = model:GetPivot().Rotation + at`, Transparency 1, CanCollide/CanQuery/CanTouch false, `CollisionGroup = STRUCTURE_GROUP` (as ComputerSpot).
   - Prompt `RadioPrompt`: ActionText `"Radio"`, ObjectText `""`, `KeyboardKeyCode = Enum.KeyCode.R`, `GamepadKeyCode = Enum.KeyCode.ButtonY`, HoldDuration 0, `MaxActivationDistance = GameConfig.Customers.InteractDistance - 2`, RequiresLineOfSight false, Enabled false, attributes `PromptKind = "Radio"`, `PlotId = plot.Name`.
8. **WorldLabels.client.lua**: branch after `"Computer"`: `elseif kind == "Radio" then prompt.ActionText = UiKit.localized("promptRadio"); prompt.ObjectText = ""; return`.
9. **Music.client.lua** (playback only; the Sound panel is unchanged):
   - `local function attributeTrack(): number?` → `player:GetAttribute("MusicTrack")` if `MusicSettings.isValidTrack` and not nil, else nil. Top-level state `trackMode: number? = nil`, `modeGeneration = 0`; `player:GetAttributeChangedSignal("MusicTrack")` → new value differs from `trackMode` → set it, `modeGeneration += 1`.
   - Loading: keep `loadedByIndex: { [number]: Sound }` (TrackIds index → loaded Sound) and `rotation: { number }` (loaded indexes in order); same warn per failed track; return when `rotation` is empty. After the existing volume/effects init and before preload: `trackMode = attributeTrack()`.
   - `playLoop()` replaces the old one:
     - `rotationPos = math.random(1, #rotation)`; loop forever: `generation = modeGeneration`, `mode = trackMode`; `index = if mode == nil then rotation[rotationPos] else mode`; `sound = if mode == 0 then nil else loadedByIndex[index]`.
     - `sound == nil` (Off, or the chosen track did not load) → wait `POLL_SECONDS` steps until `modeGeneration ~= generation`, then `continue`.
     - Else play and fade in as today; poll while `sound.IsPlaying and modeGeneration == generation and TimePosition < TimeLength - FadeOutSeconds`.
     - `switching = modeGeneration ~= generation`; `fade = if switching then Config.SwitchFadeSeconds else Config.FadeOutSeconds`; tween Volume to 0 over `fade`, `task.wait(fade)`, `sound:Stop()`.
     - Not switching: `task.wait(Config.GapSeconds)`, and when `mode == nil` advance `rotationPos = rotationPos % #rotation + 1`. A picked track therefore loops with the normal gap.
   - Off never touches `group.Volume` (the saved volume stays).
   - Studio hook `UiKit.setStudioAction("musicstate", ...)` → `{ ok = true, track = trackMode or -1, playing = <Name of the Sound under group with IsPlaying, else "">, volume = group.Volume }`.
10. **Radio.client.lua** (new LocalScript, `--!strict`, header comment naming CM2-RADIO1 and this plan):
    - Prompt tracking: copy the LotComputer pattern (`prompts` map, `DescendantAdded`, `sync` on `CompanyReady`/`PlotId` changes) with `PromptKind == "Radio"`. Enabled only when `CompanyReady == true` and prompt `PlotId == player PlotId` (owner and teammates; visitors never).
    - UI built once: `UiKit.screenGui("RadioUI", 15)`, panel Frame `RadioPanel` (`UiKit.window`, padding 12, Visible false), title label `localized("radioTitle")` size 22 with `UiKit.headerBand(title, "music", "center")`, `Controls` frame with a horizontal `UIListLayout` (Padding 8, centered), one button per `GameConfig.Music.RadioChoices` entry: `UiKit.button(controls, "Choice" .. track, localized(labelKey), SAND)`, `Size = UDim2.new(0.2, -7, 0, 76)`, `LayoutOrder` = list position, `UiKit.setIcon(button, icon, "top")`. Footer with `Status` label and `CloseButton` exactly as the Music panel (close kind, close icon, `cornerClose`, compact status width); `UiKit.bindDialog(gui, {frame, list = controls, footer, rightHeader = title}, UiTheme.Dialogs.Radio)`.
    - `render()`: `current = attribute MusicTrack (isValidTrack, nil = none)`; each button `UiKit.setSelected(button, track == current)` and `UiKit.setIconAccent(button, track == current)`. Re-render on `GetAttributeChangedSignal("MusicTrack")`.
    - `pick(track)`: ignore while `inFlight`; `inFlight = true`; `UiKit.request(businessAction, "Settings.SetMusicTrack", { track = track })`; ok with valid `data.musicTrack` → `status.Text = ""`; else `status.Text = localized(if code is RateLimited or SettingBusy then "shopErrorBusy" else "rewardErrorFailed")`; `inFlight = false`; `render()`. Returns the response.
    - Open: `PromptTriggered` for own enabled radio prompt → `UiKit.closeModals()`, `UiKit.claimModal("Radio", close)`, show, `status.Text = ""`, `render()`, start a walk-away watch (0.5 s poll; close when the root is more than `InteractDistance + 4` from the spot; token as in LotComputer). Close: `UiKit.releaseModal("Radio")`, hide. `CompanyReady` false → close.
    - Studio hooks: `"useradio"` (nearest enabled radio prompt; `NoCharacter`/`NoPrompt`/`TooFar` as `usecomputer`; opens the picker; `{ ok, open, distance }`); `"radiopick"` (arg `"0"`..`"4"`, else `{ ok = false, errorCode = "BadArg" }`; returns the `pick` response).
11. **UiTheme.Dialogs.Radio** after `Music`: `{ plaque = true, listTop = 40, footerHeight = 52, minList = 84, maxWidth = 440, maxHeight = 230, widthScale = 0.94, heightScale = 0.6 }`.
12. **Localization.lua**, en / de (in the Sound block): `promptRadio` "Radio"/"Radio"; `radioTitle` "Radio"/"Radio"; `radioJolly` "Jolly"/"Fröhlich"; `radioCalm` "Calm"/"Ruhig"; `radioDreamy` "Dreamy"/"Verträumt"; `radioMerry` "Merry"/"Festlich"; `radioOff` "Off"/"Aus"; `radioClose` "Close"/"Schließen" (picker Close). **docs/AUDIO.md**: under the track table add "CM2-RADIO1: the HQ radio picks one of these tracks per player (profile `musicTrack`, 0 = Off); no new IDs."

## Tests (headless)
| Test case file | Test name | Asserts |
|---|---|---|
| MusicSettings_Test | validates radio tracks | `isValidTrack`: nil, 0..4 true; -1, 5, 1.5, NaN, inf, "1" false; `RADIO_SLOTS == 4` |
| MusicSettings_Test | normalizes and reads tracks | `normalizeTrack(3) == 3`; nil/5/"2" → nil, "InvalidTrack"; `trackOf({})` nil, `trackOf({musicTrack = 0})` 0 |
| Protocol_Test | validates Settings.SetMusicTrack | action string; 0..4 ok; 5, -1, 1.5, NaN, "1", missing → InvalidTrack; extra key → UnexpectedField |
| SaveProfile_Test | validates the musicTrack field | nil, 0, 4 valid; 5, 1.5, "1", NaN invalid |
| PlayerSettingsService_Test | keeps the rotation on join | join → `MusicTrack` attribute nil, stored `musicTrack` nil, MusicVolume still 0.5 |
| PlayerSettingsService_Test | stores each radio choice | 0..4 each: ok, `data.musicTrack`, attribute, stored; `musicVolume` unchanged |
| PlayerSettingsService_Test | rejects bad tracks without a write | 5, -1, 1.5, "1", NaN → InvalidTrack; `{track=1, x=1}` → UnexpectedField; `store.writes` and stored value unchanged |
| PlayerSettingsService_Test | shares the music-volume bucket | `SetLimit.limit` volume sets then a track set → RateLimited; an effects set still ok |
| PlayerSettingsService_Test | round trips the radio choice | set 3; a second env on the same profile store opens the profile; `musicTrackOf` → true, 3; join → attribute 3 |
| PlayerSettingsService_Test | loads an old profile without a track | v1 profile (as the effects migration test) opens; `musicTrackOf` → true, nil; set 0 ok, stored 0 |
| GameConfig_Test | radio choices | tracks 1,2,3,4,0 in order; `labelKey` in en and de; icons non-empty; `#TrackIds == RADIO_SLOTS`; `SwitchFadeSeconds > 0` |
| Localization_Test | (existing) keeps HUD labels within 3 words | add prefixes `"radio"`, `"promptRadio"` to the `labels` `matching` list (no new test) |

Expected: **1303 / 1303** (baseline 1291 + 12, Amendment 1 adds one; if the baseline moved, baseline + 12).

## Playtest (Studio, via playtester) — Studio now (save field, world wiring)
Smoke run first. Then:
1. Own HQ: `RadioSpot`/`RadioPrompt` (PromptKind Radio, own PlotId, Enabled on the owner's client, key R) within 1 stud of the `Radio` attachment, `HqArtMode` not Primitive. Repeat for HQ levels 2-4 via `setProgression { hqLevel = n }` (it does rebuild, see Amendment 1, A3).
2. `usecomputer` at the computer → ok, `otherShown` nil; `useradio` at the radio → ok, open. Picker screenshots desktop + phone; UI probe 0.
3. Picks at least 5 s apart (shared limit 6 per 30 s). `radiopick "1"` … `"4"`: each ok with `data.musicTrack = n`; after 3 s `musicstate` → track n, playing `Track_n`, volume unchanged; the matching button lit.
4. Before any pick and after `radiopick "0"` (2 s): see Amendment 1, A4.
5. `radiopick "2"`, rejoin: attribute `MusicTrack` 2, `musicstate` playing `Track_2`.
6. See Amendment 1, A5 (two-client part moved to the RC10 live checks).

## Acceptance
- `lune run tools/check.luau` PASS (stylua, selene, headless 1303/1303, rojo build).
- Backlog Accept (a)-(e) of CM2-RADIO1 met; Studio steps 1-5 and A5 (partial) PASS with desktop + phone readings and UI probe 0.
- No new audio ID anywhere; no Part placeholder radio.

## Out of scope
- New icon art for bells, snowflake, speaker-off (follow-up, see Data and config).
- A "Mix" button to return to the rotation (nil only for profiles that never picked).
- Spatial sound, others hearing the choice, the Sound panel, effect sounds (CM2-G18S).

## Amendment 1 (2026-12-03, after the Studio playtest)
Playtest: 1a, 2, 3, 5 PASS; 1b BLOCKED, 4 FAIL (volume), 6 BLOCKED.

**Findings (code reading).**
- Volume 0: RADIO1 does not touch the volume path. The startup task reaches `music.applyServer(0.5)` → `setVolume` → `apply`, which is the only writer of `group.Volume` and **tweens** it (`GroupTweenSeconds`); Effects sets its group directly and read 1. A tween that never stepped in that Studio session (viewport 1x1, PC-22) explains group 0 with attribute 0.5; the same code read 0.5 in the CM2-MUSIC playtest. Not introduced by RADIO1; G18 kept the tween but was never Studio-verified. Not proven: A2 adds readings that tell.
- 1b: `setProgression` fires the progression handler (`main.server.lua` ~596) → `WorldService.applyHQVisual` destroys and rebuilds the HQ; every level's model is named `StarterSalesTent` (`LotArtWorld.hq`, `salesStand`). "Stayed under StarterSalesTent" is the expected name, not a missing rebuild.

**Steps.**
- A1 `Music.client.lua`: music channel `apply = function(value) group.Volume = value end` (direct, as Effects; no tween). `GameConfig.Music.GroupTweenSeconds` removed; `GameConfig_Test` line ~353 drops `"GroupTweenSeconds"` from the key list (no test count change).
- A2 `musicstate` returns also `musicVolume` (attribute `MusicVolume` or -1), `channel` (`music.current()`), `trackVolume` (`Volume` of the playing Sound, else -1).
- A3 Playtest 1b: after each `setProgression { hqLevel = n }` wait 3 s; `StarterSalesTent` has `HqLevel` n (and `HqArtPath` of tier n); its `RadioSpot` within 1 stud of the new `Radio` attachment (or the Primitive fallback when `HqArtMode` = Primitive); exactly one `RadioPrompt` in the plot, Enabled on the owner's client; `useradio` ok. End with `hqLevel = 1`.
- A4 Playtest 4: right after join (before any pick) and 2 s after `radiopick "0"`: `volume` = `musicVolume` (±0.01), `channel` = `musicVolume`, playing "" after Off. After a pick 1-4 (FadeIn + 1 s): `trackVolume` = `TrackVolume` 0.5. If `trackVolume` stays 0 while playing, tweens are frozen in that session: record BLOCKED (Studio artefact) with the readings and queue a by-ear check on a real device in the RC10 live checks; not FAIL.
- A5 Step 6: new headless test `PlayerSettingsService_Test` "keeps other players' choices": open USER and OTHER, join both, `setTrack(env, 3)` → OTHER's `MusicTrack` attribute nil, `musicTrackOf(OTHER)` → true, nil, OTHER's stored `musicTrack` nil. Studio: on the owner's client every other plot's `RadioPrompt` disabled (already read, counts as A5 PASS). The two-client check (visitor prompt disabled, visitor `musicstate` unchanged) goes to the RC10 live checks.

**Re-run:** headless check (1303); Studio smoke, 1b (A3), 3 (one pick, confirm `trackVolume`), 4 (A4). Not again: 1a, 2, 5. Owner's Studio save keeps `MusicTrack` 2 from the test; no rotation reset exists (out of scope), harmless.


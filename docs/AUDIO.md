# Audio — sources and provenance

Every sound the game loads is listed here (CM2-MUSIC, `docs/plans/CM2-MUSIC.md`, Amendment 1; CM2-G18, `docs/plans/CM2-G18.md`). Rule: no other audio IDs in the code; a track is added or swapped only through `GameConfig.Music.TrackIds` plus a row in this table, with its Studio evidence; effects only through `GameConfig.SoundEffects.SoundIds`, same creator rule, 0.1–3 s played (a PlaybackRegion slice of a longer licensed effect counts). An audio ID is allowed only if `GetProductInfo` shows `AssetTypeId == 3` and a creator from Roblox's licensed music library: Roblox (1), APMOfficial (7462718749) or DistrokidOfficial (7135127272), and it loads (`PreloadAsync`, `TimeLength > 0`).

| Key | Asset ID | Title | Creator (name, ID) | Type | Seconds | Licence | Verified |
|---|---|---|---|---|---|---|---|
| Track_1 | 9047801895 | Twelve Days Of Christmas (Instrumental) | APMOfficial, 7462718749 | Audio (3) | 103.7 | Roblox licensed music library (partner upload), usable in any experience | 2026-11-28, playtester, Studio Edit, GetProductInfo + PreloadAsync; owner approved by preview link, owner listening done via store preview |
| Track_2 | 140169923347660 | Festive Calm | DistrokidOfficial, 7135127272 | Audio (3) | 106.0 | Roblox licensed music library (partner upload), usable in any experience | 2026-11-28, playtester, Studio Edit, GetProductInfo + PreloadAsync; owner approved by preview link, owner listening done via store preview |
| Track_3 | 119871365837884 | Silent Night (Dreamy Christmas Ambient) | DistrokidOfficial, 7135127272 | Audio (3) | 174.0 | Roblox licensed music library (partner upload), usable in any experience | 2026-11-28, playtester, Studio Edit, GetProductInfo + PreloadAsync; owner approved by preview link, owner listening done via store preview |
| Track_4 | 1838667168 | We Wish You A Merry Christmas (Instrumental) | APMOfficial, 7462718749 | Audio (3) | 133.0 | Roblox licensed music library (partner upload), usable in any experience | 2026-11-28, playtester, Studio Edit, GetProductInfo + PreloadAsync; owner approved by preview link, owner listening done via store preview |
| `Click` | `rbxasset://sounds/volume_slider.ogg` | volume_slider (engine content) | Roblox client, built-in | built-in sound file | short click | ships with the Roblox client; no upload, no asset ID | `UiTheme.ClickSound`; built-in, no Creator Store check needed; plays in `SoundService.Effects` (CM2-G18) |
| Cash | 17208380755 | Roblox GUI - Purchase | Roblox, 1 | Audio (3) | unverified | Roblox licensed library, usable in any experience | 2026-12-03 Creator Store search (`search_asset`, free), agent pick; GetProductInfo + PreloadAsync + TimeLength to be verified in the Studio batch; query `Roblox GUI` |
| Error | 17208353912 | Roblox GUI - Negative | Roblox, 1 | Audio (3) | unverified | Roblox licensed library, usable in any experience | 2026-12-03 Creator Store search (`search_asset`, free), agent pick; GetProductInfo + PreloadAsync + TimeLength to be verified in the Studio batch; query `Roblox GUI` |
| Notice | 17208361335 | Roblox GUI - Notification High | Roblox, 1 | Audio (3) | 1.5 | Roblox licensed library, usable in any experience | measured 2026-12-02 (CM2-G18 step 0), agent pick 2026-12-03 |
| StormWind | 97357579003831 | Wind Sounds: Strong Wind Through Swedish Forest | DistrokidOfficial, 7135127272 | Audio (3) | ~210 (planner note, unverified; loop, limit 5-240 s) | Roblox licensed music library (partner upload), usable in any experience | 2026-12-03 Creator Store search (`search_asset`, free), agent pick; GetProductInfo + PreloadAsync + TimeLength to be verified in the Studio batch; query `wind`; alternates 88733565266906 "Wind Loop", 116565742544806 "The Wind (Ambience Version)" |

Track_n is the `Sound` name under `SoundService.Music`, in `TrackIds` order (owner decision 2026-11-28, "ja nimm die 4"). Playback starts at a random track and wraps in this order.

CM2-RADIO1: the HQ radio picks one of these tracks per player (profile `musicTrack`, 0 = Off); no new IDs.

## Winter tracks (CM2-SEASON2-c)

`GameConfig.Music.WinterTrackIds` ships empty: in the Winter season the music plays `TrackIds` (`MusicSettings.listFor` gives "Christmas") until CM2-SEASON2-c2 adds 4 ids under the creator rule above, each with a row in this table (`Sound` names `WinterTrack_n`). The radio's slots 1-4 then index the Winter list while the season is Winter.

## Sound effects (CM2-G18): shipped

`GameConfig.SoundEffects.SoundIds` holds Cash, Error and Notice (agents' pick 2026-12-03, DECISION_LOG "agents pick the licensed sound IDs"; rows above). No PlaybackRegion slice is configured; Cash and Error lengths are unverified, so the Studio batch checks `TimeLength` (0.1–3 s) and load, and adds a slice only if one is longer.

Step 0 evidence (2026-12-02, playtester, Studio Edit, `search_asset` + GetProductInfo + PreloadAsync; PASS = `AssetTypeId == 3`, allowed creator, loaded, 0.1–3 s):

| Key | Result | First PASS row or closest candidate |
|---|---|---|
| Cash | FAIL | 6 candidates, none by an allowed creator |
| Notice | PASS | 17208361335 "Roblox GUI - Notification High", Roblox (1), 1.5 s; not shipped (step 0d needs at least 2 keys) |
| Error | FAIL | closest 140009716850576 "ERROR 264", DistrokidOfficial (7135127272), 94.8 s (over the 3 s maximum) |
| Click | built-in | `rbxasset://sounds/volume_slider.ogg` (row above) |

Search 2026-12-03 (agent, read-only Studio `search_asset`, free assets): Cash 17208380755 and Error 17208353912 picked from query `Roblox GUI` (creator Roblox); Notice re-used. Lengths and load unverified until the Studio batch.

## Snowstorm wind (CM2-STORM): shipped

`GameConfig.Storm.WindSoundId` = 97357579003831 (agents' pick 2026-12-03, a loop, limit 5-240 s); length and load are unverified until the Studio batch (`TimeLength`, `PreloadAsync`).

Step 0 evidence (2026-12-02, playtester, Studio Edit, queries `wind`, `blizzard`, `winter wind`, `howling wind`; PASS = `AssetTypeId == 3`, allowed creator, loaded, 5–120 s):

| Key | Result | First PASS row or closest candidate |
|---|---|---|
| StormWind | FAIL | 6 candidates by allowed creators, all longer than 120 s |

Search 2026-12-03 (agent, read-only Studio `search_asset`): StormWind 97357579003831 picked (DistrokidOfficial, free, ~210 s per planner note, within 5-240 s loop limit, R3).

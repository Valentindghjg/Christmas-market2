# Progress archive: CM2-44, CM2-35a, CM2-STORMWIND, CM2-G18S (2026-12-03)

## 2026-12-03 CM2-44 Removal of all Codex/CC0 models, code lane (tier S, plan `docs/plans/CM2-44.md`; code `173c32e`)
- Deleted `AssetCatalog.lua` and its Studio test; `WorldService`: `salesStand`, `cloneArt`, `levelArt` removed, HQ level 1 without art falls back to the Part tent, DecorFences uses only `LotArtWorld.decorFence` (no fallback). Outside the plan: `tests/headless/run.luau` (path registration) and `tools/art/art.luau` (error example text), both needed for the acceptance grep and the headless run.
- Check (reviewer rerun): `CHECK PASS stylua=ok selene=ok tests=1310/1310 rojo=ok` (baseline 1313, minus 3 as planned); `grep -rn "AssetCatalog\|MarketStarter\|FenceWooden\|MarketPavilion" src tests tools` no matches; ui_scan 0 (implementer).
- Studio (playtester): pre-check PASS; P1 (edit mode) 99 Models in `ArtAssets`, all `ArtSource` "blender", 0 to destroy (the CC0 templates were already gone from the open place); P2 count 0 PASS; smoke 13/13; P3 no `[ART]` warning, all 6 `StarterSalesTent` `HqArtMode` "Art". Plan-wording deviation: the plan said "nil (art present)", the code sets "Art" when art is present (`LotArtWorld.lua:57`) and "Primitive" otherwise; "Art" meets the intent, not a failure. Nothing saved or published.
- PC-20 (owner saves the open place once so the clean state is on disk) stays open; it blocks only persistence, the plan's acceptance ("P1-P3 PASS, owner save step filed") is met, so CM2-44 is ticked. Own decisions: none beyond names. Docs: backlog ticked, index row removed and renumbered.

## 2026-12-03 CM2-35a Lot appeal and server sales stats (tier L, plan `docs/plans/CM2-35a.md` + Amendments 1-4; code `7aba6a8`)
- Schema 29: `appeal` and bounded `salesStats` (30 days, 32 species); `Appeal` and `SalesStats` shared modules, price tolerance in `CustomerSelection.choose`, appeal advances in `tickDayAll` (loaded time only), Analytics summary carries `stats` and `appeal`. `MaxToleranceBonus = 0.02` ships in RC10 (settled: owner's release plan, confirmed by the base chat 2026-12-03). Own decisions: minor, accepted.
- Check (reviewer rerun): `CHECK PASS stylua=ok selene=ok tests=1332/1332 rojo=ok`.
- Studio (playtester): full run 103 steps, 102 PASS, step 97 FAIL (test-step bugs, fixed by A3/A4); unit runner 1321/1321 (1332 minus 11 headless-only checks). Re-run after A4: smoke 13/13 PASS, step 97 PASS ("appeal 89.75 after 35 s, sold today 27, kept across rejoin"). No [ChristmasMarket2] errors; pre-existing "[ART] MissingArtAsset Trees/FrostcrownFir/Small" filed as CM2-FIRSMALL.
- Docs: backlog ticked, FIRSMALL filed, index row removed, new row added and renumbered.

## 2026-12-03 CM2-STORMWIND Wind loop for the snowstorm (tier S, no plan; lane 2)
- `GameConfig.Storm.WindSoundId = 97357579003831` (DistrokidOfficial "Strong Wind Through Swedish Forest", ~210 s loop per the 2026-12-02 note); `docs/AUDIO.md` StormWind row, heading "shipped", alternates 88733565266906 and 116565742544806. No test checks `WindSoundId` (none added, per the entry).
- Check (reviewer, worktree): `CHECK PASS stylua=ok selene=ok tests=1310/1310 rojo=ok`.
- Search: read-only Studio `search_asset` 2026-12-03 (playtester; creator and type via GetProductInfo). Length and load were not verifiable in Edit mode, so the row says "unverified".
- Studio: deferred (batch): `TimeLength` and `PreloadAsync` of the ID, then `stormNow` warning/end/auto check (queued in "Studio-Test ausstehend"). Not claimed as run.

## 2026-12-03 CM2-G18S Effect sound IDs picked by the agents (tier S, no plan; lane 2)
- `GameConfig.SoundEffects.SoundIds` = Cash 17208380755 ("GUI - Purchase"), Error 17208353912 ("GUI - Negative"), Notice 17208361335 ("GUI - Notification High"), creator Roblox; `GameConfig_Test` approved table updated; `docs/AUDIO.md` rows and the rule line "0.1-3 s played (a PlaybackRegion slice counts)". No `Regions` or `Effects.lua` change (Cash and Error lengths unverified; Notice 1.5 s measured 2026-12-02).
- Check (reviewer, worktree): `CHECK PASS stylua=ok selene=ok tests=1310/1310 rojo=ok`; implementer: ui_scan 0.
- Search: read-only Studio `search_asset` 2026-12-03 (playtester; creator and type via GetProductInfo); load and `TimeLength` not verifiable in Edit mode.
- Studio: deferred (batch): `TimeLength` 0.1-3 s and load for Cash and Error (slice if over 3 s), then G18 playtest steps 1-8 (`docs/plans/CM2-G18.md`); queued, CM2-G18 stays open. Not claimed as run.


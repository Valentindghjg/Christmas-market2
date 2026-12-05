# Progress log

Older entries: one file per task or day in [archive/](archive/) named `PROGRESS_<first date>_to_<last date>[_<task ID>].md`, from 2026-11-19. Find an ID with `grep -rn <ID> docs/archive/`; read them only when a task needs that history.
Archive pointer lines of 2026-11-25 to 2026-12-04 (one per archived entry): [archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md](archive/PROGRESS_ARCHIVE_POINTERS_2026-11-25_to_2026-12-04.md) (CM2-SLIM run 19).
Entries of 2026-12-04 (CM2-SLIM run 19 to CM2-EVENTART Phase B, 7 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md](archive/PROGRESS_2026-12-04_to_2026-12-04_SLIM21.md) (CM2-SLIM run 21).
Entries of 2026-12-04 to 2026-12-05 (CM2-EVENTROBUX committed to CM2-32/33b merged with G9d-b, 14 entries, verbatim): [archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SAVETOL-A2.md) (CM2-SAVETOLERANT Amendment 2).
Entries of 2026-12-05 (CM2-RECEIPTCAP to CM2-TUT5/CHECKOUTCARRY, 17 entries, verbatim): [archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md](archive/PROGRESS_2026-12-05_to_2026-12-05_A3REVIEW.md) (reviewer, size rule 20 KB).
Entries of 2026-12-05 and 2026-12-04 from the CM2-RECEIPTCAP/DECORECON-b era and older (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_EVENTROBUX-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD to the CM2-GAMEPAD merge (verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_SHOPAPPEAL-a-move.md)
Entries of 2026-12-04 and 2026-12-05 from CM2-GAMEPAD (12-05 review) and older (16 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md](archive/PROGRESS_2026-12-04_to_2026-12-05_FULLFIX-move.md)
Entries of 2026-12-05 from the 32/33b merge into REBIRTH, SHOPAPPEAL-a, the RC10 batch, G9d-b, FULLFIX, ROBUXID, EVENTROBUX-m, SPT-MERGE and SAVETOLERANT (14 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_REBIRTH-move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_REBIRTH-move.md)
Archived 2026-12-04 to 2026-12-05 (SEASON2-a, PLACEBAR-CLOSE, DECORECON-a, SLIM run 19, CM2-50 and older of that window): [archive/PROGRESS_2026-12-04_to_2026-12-05_RC10-window.md](archive/PROGRESS_2026-12-04_to_2026-12-05_RC10-window.md).
Entries of 2026-12-05 (CM2-SHOPAPPEAL-a to CM2-SAVETOLERANT Amendment 2, 12 entries, verbatim, moved by the reviewer, size rule 5c): [archive/PROGRESS_2026-12-05_to_2026-12-05_SHOPAPPEAL-b-A3move.md](archive/PROGRESS_2026-12-05_to_2026-12-05_SHOPAPPEAL-b-A3move.md)

## 2026-12-05 CM2-SEASON2-m2 Winter decor New Year Clock and Snow Castle built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Decor/{WinterCountdownClock,WinterSnowCastle}/{build.py,asset.json,model.blend}`, 4 previews in `assets/art/previews/Decor/`; MODEL_INTEGRATION "Decor art (CM2-SEASON2-m)" m2 lines, Neon and deviations. ArtPalette and kit untouched.
- `CM2_KIT_OK`: WinterCountdownClock 1472 tris / 9 MP (budget 2400 / 10), WinterSnowCastle 2622 / 9 (3200 / 10); no reductions needed. Bounds inside the envelopes (4 x 4 x 12, 8 x 8 x 10), one `COL_Body` each, no attachments; one static Neon object each, `Face__LightWarm` (clock dials) and `Glow__LightWarm` (castle windows); island read-back 0 floating parts (65 and 81 islands).
- Render rounds: clock 2 (snow drifts raised to rest on the ground and gift ribbons to z 0..0.47: the plan values reached 0.35 and 0.01 below it), castle 1. README checklist 1-7 PASS on both `preview_34.png`; `_front.png` reads as a street clock at five to twelve and as a snow castle with gate, lit windows and flags; the castle 3/4 view is at least as rich as `previews/Decor/MarketChristmasPyramid.png`.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 20 pending (goods 1-16 and the four winter decor, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

- Review (reviewer): `lune run tools/check.luau` CHECK PASS, tests 1591/1591; provenance, K.ball detail, no K.wheel, Neon only on the two named glow parts, no .rbxm or build output in the diff, PC-53 and index row 24 consistent; Amendment 1 accepts the three look notes. Studio: not run.
## 2026-12-05 CM2-SEASON2-m1 Winter decor Snow Lantern and Ice Swan Sculpture built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Decor/{WinterSnowLantern,WinterIceSculpture}/{build.py,asset.json,model.blend}`, 4 previews in `assets/art/previews/Decor/`; MODEL_INTEGRATION section "Decor art (CM2-SEASON2-m)" (m1 lines). ArtPalette and kit untouched.
- `CM2_KIT_OK`: WinterSnowLantern 1268 tris / 5 MP (budget 1600 / 10), WinterIceSculpture 1120 / 6 (1600 / 10); no reductions needed. Bounds inside the envelopes (4 x 4 x 4, 4 x 4 x 7), one `COL_Body` each, no attachments; one Neon object `Glow__LightWarm` on the lantern only.
- Render rounds: lantern 2 (snow drifts raised to z 0.35 / 0.25: the plan values dipped 0.1 below the ground), sculpture 1. README checklist 1-7 PASS on both `preview_34.png`; compared with `previews/Decor/MarketChristmasPyramid.png`. Observation for the planner: the swan's feathers (0.12 thick, beta 25) read as thin edge-on strips in `_front.png`; the 3/4 view shows the fanned wings.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 18 pending (goods 1-16 and the two m1 decor, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-SEASON2-b2b Winter goods 13-16 built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Goods/{SparklerBox,RocketBundle,FireworkFountain,FireworkBattery}/{build.py,asset.json,model.blend}`, 12 previews in `assets/art/previews/Goods/`; MODEL_INTEGRATION "Goods art (CM2-SEASON2-b1)" b2b lines and the Contract-line Neon exception. ArtPalette untouched.
- `CM2_KIT_OK` (final, with the ribbon): SparklerBox 852 tris / 8 MP, RocketBundle 884 / 8, FireworkFountain 964 / 8, FireworkBattery 1300 / 8 (without the ribbon 660 / 692 / 772 / 1108); no reductions needed. Max horizontal radius 1.70 / 1.29 / 1.92 / 1.94 (limit 2.6); `TreeBase` at the origin, one `COL_Body` each, `WrapOverlay__WrapRibbon` and exactly one Neon object `Glow__LightWarm` in each export report, no light, particle or script objects; export PASS for all four; island read-back: 0 floating parts.
- Render rounds: SparklerBox 1, RocketBundle 2 (sign stick run into the star, ribbon embedded 0.01 around the stick), FireworkFountain 2 (ribbon depth 1.64 so the bow stays inside the 2.4 envelope), FireworkBattery 2 (plan Amendment 1: tube mouths as gold rims with dark holes, so the 3/4 view reads as firework tubes, not battery terminals; envelope Y widened to 2.8 for the bow at y -1.38, height now 4.31). The three gap fixes were accepted in Amendment 1. README checklist 1-7 PASS on the final renders; the Blender previews show `Glow` unlit (Neon only glows in Roblox).
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 16 pending (goods 1-16, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-SEASON2-b2a Winter goods 9-12 built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Goods/{WinterJacket,Toboggan,SkiSet,Snowboard}/{build.py,asset.json,model.blend}`, 12 previews in `assets/art/previews/Goods/`; MODEL_INTEGRATION "Goods art (CM2-SEASON2-b1)" b2a lines. ArtPalette untouched; no Neon.
- `CM2_KIT_OK` (final, with the ribbon): WinterJacket 880 tris / 8 MP, Toboggan 680 / 7, SkiSet 1064 / 8, Snowboard 844 / 7 (without the ribbon 688 / 488 / 872 / 652); Toboggan above the 600 floor without its fallback. All inside the plan envelopes, max horizontal radius 1.19 / 1.67 / 1.82 / 1.48 (limit 2.6); `TreeBase` at the origin, one `COL_Body` each, `WrapOverlay__WrapRibbon` in each export report; export PASS for all four; island read-back: 0 floating parts.
- Render rounds: 2 each. WinterJacket: pocket zips turned onto the body faces (they hung in front of the 8-sided body); all four: ribbon bands sized to embed 0.01 (read-back showed 0.01-0.03 slits or bare touching). README checklist 1-7 PASS on the final renders.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 12 pending (goods 1-12, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-SEASON2-b1b Winter goods 5-8 built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Goods/{KnitMittens,SnowBoots,IceSkates,Snowshoes}/{build.py,asset.json,model.blend}`, 12 previews in `assets/art/previews/Goods/`; MODEL_INTEGRATION "Goods art (CM2-SEASON2-b1)" b1b lines.
- `CM2_KIT_OK` (final, with the ribbon): KnitMittens 1268 tris / 8 MP, SnowBoots 1000 / 8, IceSkates 1164 / 8, Snowshoes 876 / 6 (without the ribbon 1076 / 808 / 972 / 684). All inside the plan envelopes, max horizontal radius 1.95 / 2.05 / 1.66 / 1.42 (limit 2.6); `TreeBase` at the origin, one `COL_Body` each, `WrapOverlay__WrapRibbon` in each export report; export PASS for all four; island read-back: 0 floating parts.
- Render rounds: KnitMittens 1, SnowBoots 1, IceSkates 1, Snowshoes 2 (read-back gaps: post cap 0.16 high at z 4.775, shoes at y 0.30 / 0.20 so they lean on the post and each other). README checklist 1-7 PASS on the final renders.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 8 pending (all eight goods, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-SEASON2-b1a Winter goods 1-4 built (modeler, wip/CM2-SEASON2; tier MODEL, quality A, post-ad, not committed)
- New: `assets/art/source/Goods/{FirewoodBundle,WoolScarf,SnowShovel,WoodenSled}/{build.py,asset.json,model.blend}`, 12 previews in `assets/art/previews/Goods/`; `ArtPalette` keys `WoolBlue`, `WrapRibbon`; MODEL_INTEGRATION "Goods art (CM2-SEASON2-b1)".
- `CM2_KIT_OK` (final, with the ribbon): FirewoodBundle 1232 tris / 7 MP, WoolScarf 1160 / 8, SnowShovel 1104 / 7, WoodenSled 860 / 6 (without the ribbon 1040 / 968 / 912 / 668). All inside the plan envelopes, max horizontal radius 2.30 / 1.54 / 1.75 / 1.68 (limit 2.6); `TreeBase` at the origin, one `COL_Body` each; export PASS for all four.
- Render rounds: FirewoodBundle 2 (7-sided logs left gaps to the base and between rows: r 0.42 circumradius, ends 0.33), WoolScarf 2 (green strip slit: 0.40 wide), SnowShovel 1, WoodenSled 2 (slats-to-rails slit: rails y 0.04). README checklist 1-7 PASS on the final renders; no floating parts.
- `rojo build release.project.json` + `art.luau verify release.rbxlx`: 137 integrated, 4 pending (the new goods, BLOCKED until the PC upload), 0 failed; `lune run tools/check.luau`: CHECK PASS, tests 1591/1591 (unchanged). Studio: not run (plan: none before the upload).

## 2026-12-05 CM2-RC10-FULLFIX2 committed on wip/CM2-RC10-FULLFIX2 (reviewer, tier S, plan docs/plans/CM2-RC10-FULLFIX2.md; branch from main bc7421c9, not merged to main)
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1755/1755; no src/ change (tests/studio expectations and TEST_PLAN only).
- Classification: the three playtest FAILs also occur on main bc7421c9: 72 expected Robux rows not ready (stale since ROBUXID), 51c crate pile-up left by step 112, 105 leftover trees on R's lot blocking V0/V90.
- Fixes: 72 expects ready true; 51c measures the crate delta; 112 records and always restores the DecorToyTrain crate count (also on failure); 105 stores blocking trees first (batches of 8, 11 s pause, both passes) and names the single blocker.
- Studio: covered by the REBIRTH full run (merged into wip/CM2-REBIRTH); not run on this branch.

## 2026-12-05 CM2-SHOPAPPEAL-a, -b, -c and CM2-SHOPART15 merged to main (reviewer; merge faefa5ee of `wip/CM2-SHOPAPPEAL-c` 8d97a612 onto main 6f5118fe, merge chain (6b)-(6d))
- Check on the merge: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1755/1755; `ui_assets.luau check` ok (152 required pieces); no conflicts.
- Studio 8d97a612 (final short run): smoke + 110/111/112 16/16 PASS; C2 5/5 "Place it now" clicks never silent; desktop "+" opens Cash; Tired offer shows and fits; phone 666x374: visible "+" opens Cash, 4 decor product pictures fully visible with the badge under the name, celebration close and offer close show only the red X, Starter "6x the value" fits, toast clear of HUD and "+"; console clean.
- Owner Studio check 2026-12-05 ~19:00 CET, the 14-point list on 25e38152: no findings ("ich habe den test gemacht und keine fehler gefunden").
- Earlier runs: 110/111 runner PASS at 6f49c3b7; desktop M1-M5 PASS; Shortfall/M4, gamepad cash and the "N min" line PASS; 112 + toast/celebration + rate limit + exclusions PASS at 55079984; Amendment 3 phone items PASS at 45afbe02.
- Not testable via MCP (added to the RC10 live check (8)): the cross-client toast (solo Play only); the real ProcessReceipt replay.
- Backlog: SHOPAPPEAL-a, -b, -c and SHOPART15 (Phase A + B) ticked (SHOPART17B stays open); 4 queue entries and index rows 5-8 removed, 51 rows; merge chain (6b)-(6d) DONE; phone look notes (229x120 shop list with big "X Close", Starter card name and contents cut, "Decorat/e" HUD label, toast waits during the snowstorm banner by design) added to CM2-POLISH.

## 2026-12-05 CM2-REBIRTH Amendment 2 and merge of SHOPAPPEAL-c committed on wip/CM2-REBIRTH (reviewer, tier L, Studio pending; not on `main`)
- Merge of `wip/CM2-SHOPAPPEAL-c` 55079984 (main 3b349d2c + SHOPAPPEAL a+b+c) into REBIRTH, committed alone; schema 33 chain 29 to 31 to 32 to 33 with the SaveTolerance hold/restore placement as on main; SaveMigration_Test asserts SCHEMA_VERSION; the TECHNICAL_ARCHITECTURE SAVETOLERANT line says 33 on this branch. Merge check 1781/1781.
- Amendment 2 (A7-A9, plan `docs/plans/CM2-REBIRTH.md`): `SaveTolerance.afterRebirth` drops held trees, stock, orders and progression, moves held placed decor with a text itemId into the held crate (+1 each), keeps decor, boosts, tutorial, goalStep and unknown keys; tolerant `Rebirth.isValid` (count 0..1000, paidCash integer >= 0, unknown keys stay), `effectiveCount` caps the multiplier at MaxRebirths, `notePaidCash` never lowers.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1785/1785 (1781 + 4).
- Reviewed: no paid item is dropped (crate, boosts and decor stay, placed decor goes to the crate, a non-table crate keeps decor placed); corrupt records (non-integer, negative, NaN, count over 1000) still refused; unknown record keys survive a rebirth; own decisions (nil/integer held count for the move, `afterRebirth(nil)` no-op, extra asserts) are minor.
- Studio: deferred (batch), release gate: smoke + step `107 REBIRTH` incl. 1a/3b + a full run on this head; schema 33 only if green by Sun 2026-12-06 12:00 CET, else the optional-field variant. Not run.

## 2026-12-05 CM2-REBIRTH reviewed and committed on wip/CM2-REBIRTH (reviewer, tier L; wip, Studio pending)
- Review: plan plus Amendment 1 (A1-A6) done. Schema 29 to 33 migration versioned and tested (old saves load, missing record becomes {0,0}, broken record refused); every check in `_rebirth` runs before the first change, a repeated Confirm hits StaleRebirth or the request record; own 2/60 s limiter plus the global one; `TEST_FIELDS.rebirths` only reachable through the Studio hook; `summaryOf` clamps cash to 1e12; paid cash kept as min(cash, paidCash); en and de keys; no product, no Creator Hub.
- Checks: `lune run tools/check.luau` CHECK PASS stylua ok, selene ok, tests=1606/1606, rojo ok.
- Own decisions accepted as minor details. Existing tests changed only by the schema 29 to 33 expectation.
- Studio: pending (wip branch, no merge before SEASON2-D and RC10; REBASE: the 29 to 33 step becomes 31 to 32 to 33 after the post-ad rebase). PROGRESS archiving (20 KB rule) happens on main at merge.

## 2026-12-05 CM2-SHOPAPPEAL-b committed on wip/CM2-SHOPAPPEAL-b (reviewer, tier M, Studio pending; not merged to main)
- Branch from `wip/CM2-SHOPAPPEAL-a` 028fe8a8; plan `docs/plans/CM2-SHOPAPPEAL-b.md` with Amendments 1-2 (tree text with brackets, buy error takes the From line on phones, "+" tap area clamped on screen).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1688/1688 (-a 1672 + 16).
- Reviewed: SessionStatsService read only (poll of `valueProbe`, no save, money or inventory write); `Shop.Catalog` `stats` = five numbers of the caller's own active save, validated by `ShopValue.clean` on the client; no new product or grant; six keys en + de in KID3 `TOAST_KEYS`; art keys with today's look as fallback; D-pad right shortcut blocked by held window, selection, text box and a bound mode (stocking).
- Studio: deferred (batch), step 111 plus the real-click list and smoke on the build merged with -a and `main`. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-c committed on wip/CM2-SHOPAPPEAL-c (reviewer, tier L, Studio pending; not merged to main)
- Branch from `wip/CM2-SHOPAPPEAL-b` e97ba052, code commit b297c169; plan `docs/plans/CM2-SHOPAPPEAL-c.md` (one clarification line: the first announce is sent at once, so 6 waiting + the sent one; the test sets up one sent toast first).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1702/1702 (-b 1688 + 14).
- Reviewed: `onGranted` only after `ledger:finish` in `_process` with `options == nil` (not on Done, Other/Applied, any NotProcessedYet, Studio hooks); pass only when not owned before; pcall around the hook, decisions unchanged; toastable = PremiumDecor, SpecialTrees, Event, Passes (no cash, boosts, VipGuest, Starter); broadcast = DisplayName (<= 32 bytes) + product key; gap 20 s, queue 5, age 120 s; `SocialToast` remote drains client sends; `socialToastPreview` Studio only, grants nothing; four keys en + de in KID3; art keys with today's look as fallback; no grant, product or schema change.
- Studio: deferred (batch), step 112 plus the two-client real-click checks on the build merged with -a, -b and `main`. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-a merged into wip/CM2-SHOPAPPEAL-b (reviewer, merge commit on `wip/CM2-SHOPAPPEAL-b`; not on main)
- Merged `wip/CM2-SHOPAPPEAL-a` c54a692d (contains `main` 3b349d2c) into -b (31b32033 / e97ba052); no code conflicts (UiKit sliceBusy guard plus requestShop, UiTheme Cashier2/3 icons plus -b HUD layout, ShopView -b value row with ROBUXID tabs, RunPlaytest steps 104, 105, 106, 110, 111 in order); docs merged from both sides, index 54 rows.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1738/1738 (combined a+b build).
- Studio: deferred (batch), steps 110 and 111 plus smoke and the real-click lists run on this merged head. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-b merged into wip/CM2-SHOPAPPEAL-c (reviewer, merge commit on `wip/CM2-SHOPAPPEAL-c`; not on main)
- Merged `wip/CM2-SHOPAPPEAL-b` 6f49c3b7 (a + b + `main` 3b349d2c) into -c (3f290130); no code conflicts (147 files); docs merged from both sides (-c plan kept with its clarification, index 54 rows, -c at row 7).
- Reviewed in the merged `MonetizationService`: `_announce` only at `_process` step 4 after `ledger:finish` with `options == nil`, and for a pass only when not owned before; SocialToast wiring next to OfferService; runner steps 104, 105, 106, 110, 111, 112 in order; KID3 TOAST_KEYS 32 keys.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1752/1752 (a+b+c).
- Studio: deferred (batch), step 112 plus the two-client real-click checks on this merged head. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-b Amendment 3 committed on wip/CM2-SHOPAPPEAL-c (reviewer, tier M, Studio pending; not on main)
- Fixes the Studio phone findings at 6f49c3b7: "+" tap area clamped to gui y >= -topbar rise (hit y -58, Face inside), close "X" icon-only and centred, Starter value key `shopHeroValueShort`, shorter `shopErrorBusy` (only generic busy/rate-limit toasts use it; the shorter text is fine).
- Test: "cash plus" now runs the real inputs 666x295 and 1564x672 with the top bar and `UiTheme.onScreen`, pins hud.y -50, hit.y -58, Face offset 8. Own decisions of the implementer (local Size type, extra layoutIcon call, comment wording) are minor.
- Own doc fix: `CM2-SHOPAPPEAL-a.md` M2 expectation "Mode" to "Modal" (OfferRotation checks Modal first; the layout bar holds one).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1752/1752.
- Studio: deferred (batch), queued: smoke, phone "+" tap on the visible "+", the three texts fit, `OfferState` "Modal", -c step 112 and C1-C5 on this head. Not run.

## 2026-12-05 CM2-SHOPART15 Phase A: Batches 15-16 and 4 product pictures cut (reviewer, tier S, plan `docs/plans/CM2-SHOPART15.md`, commit 4973cf02)
- `tools/ui/cut_raw.py`: `CM2_RAW_DIR`, a `fit` mode in `finish`, 7 `SOURCES` and 5 `LAYOUTS` rows; 14 new PNGs in `assets/ui/png/art/` and 14 `art_` manifest entries; existing PNGs byte-identical; raw files untouched and not staged.
- Looked at btn_cash_plus, fx_burst (soft glow, empty centre), toast_plate (holly outside the 9-slice centre 120..480) and product_DecorSnowGlobe: one clean motif each, no text.
- Checks (implementer, re-run in the worktree): `ui_assets.luau check` ok (152 required pieces), `lune run tools/check.luau` PASS tests 1701/1701 (count unchanged, art/tooling only).
- Docs: PC-55 (upload of the 14 keys; owner runs `lune run tools/ui/ui_assets.luau upload; lune run tools/ui/ui_assets.luau status`) filed, PC-46 file-name rule fixed (not icon_sheet_14/15), row 38h status Phase A done, row 38h2 CM2-SHOPART17B filed; index 55 rows.
- Studio: not run (art only); Phase B (`generate`, Studio case) waits on PC-55.

## 2026-12-05 PC-55 done: 14 SHOPAPPEAL pictures uploaded (reviewer, docs, commit 2203d895)
- Owner ran the upload ("PC-55 erledigt"); diff checked: only `assets/ui/uploads.json`, +14 entries with `decalId` and `imageId` for the 14 keys of PC-55. No code changed, so no check re-run; Studio: not run. CM2-SHOPART15 Phase B (`generate`, Studio case, queue line) is next; backlog, index and PC-55 Erledigt updated.

## 2026-12-05 CM2-SHOPART15 Phase B committed and merged into wip/CM2-SHOPAPPEAL-c (reviewer, tier S)
- `wip/CM2-SHOPART15-B` 09311370 (from `origin/main` 6f5118fe): `generate` added 14 `art_` lines to `src/shared/UiAssets.lua`; the 14 ids match `assets/ui/uploads.json` (imageId per key, checked); new test "Batch 15-17 keys (CM2-SHOPART15)" in `UiAssets_Test`.
- Check on the branch: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1702/1702; `ui_assets.luau check` ok (152 pieces).
- Merged into `wip/CM2-SHOPAPPEAL-c` (8bc6e88f); doc conflicts (BACKLOG_INDEX, CLAUDE_BACKLOG, PROGRESS) kept both sides.
- Merged-head checks: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1753/1753; `ui_assets.luau check` ok (152 pieces).
- Studio: deferred (batch), SHOPART15 look check queued with the a+b+c re-test (new art shows).

## 2026-12-05 CM2-SHOPAPPEAL-c Amendment 1 committed on wip/CM2-SHOPAPPEAL-c (reviewer, tier L, Studio pending; not on main)
- Fixes the intermittent silent "Place it now" (Studio at 55079984): the card auto-hid after 6 s, so a late click hit nothing; now `showSeconds` 10, hover on card or button holds it up to 10 s more (`holdMaxSeconds`, re-check every 0.5 s, token-guarded).
- `SocialToast.placeChoice` returns Place only with an itemId, a crate with room and an item with count > 0; the listener refreshes the summary at most once (`refreshed` true can never return Refresh, and `context.refresh` does not fire the listener), then places or opens the crate; the server still checks Decor.Place. A missing item never places. Catalog case is not a bug (the modal closes the tray, hint shows).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1754/1754 (1753 + "place choice").
- Studio: deferred (batch), queued: C2 x5 real clicks right after a grant plus the Catalog case within 2 s, on this head with the pending a+b+c and SHOPART15 items. Not run.

## 2026-12-05 CM2-SHOPAPPEAL-b Amendment 4 and CM2-SHOPAPPEAL-c Amendment 2 committed on wip/CM2-SHOPAPPEAL-c (reviewer, tier M look fixes, Studio pending; not on main)
- Fixes the Studio findings at 45afbe02: the 4 PremiumDecor pictures hidden by the "+10% customers" badge (badge now in the empty perk row via `ShopView.decorBadgeRow`, card heights unchanged); the stray "x" next to the red X on the celebration close (`UiKit.glyphClose`, glyph rule extracted to `applyGlyphOnly`, `cornerClose` phone branch behaves as before).
- Phone toast over "Free bay": ruled a 3D world label, no layout change; `UiTheme_Test` "social toast row" now uses real sizes plus top bar and asserts the toast never covers the "+".
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1755/1755 (1754 + "decor badge in the perk row").
- Studio: deferred (batch), queued with the a+b+c run: product pictures visible with the badge below the name, celebration close only the red X, phone toast clear of `Hud` and `CashPlus`. Not run.

## 2026-12-05 Merge origin/main bc7421c9 into wip/CM2-REBIRTH (CM2-REBIRTH, tier L, schema 33; reviewer, merge commit faccbc5d)
- Only doc conflicts (BACKLOG_INDEX, CLAUDE_BACKLOG, PROGRESS); code and art merged cleanly; steps 104-107 and 110-112 present, REBIRTH is step 107.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1788/1788; ui_assets check ok (implementer).
- Studio: not run on this head. Needed before the merge to `main`: smoke + step 107 incl. 1a/3b + a full run (backlog Launch order (7), index row 6).

## 2026-12-05 CM2-SEASON2-a on wip/CM2-SEASON2 after the REBIRTH merge (reviewer, tier L, Studio pending; not on main)
- Merge commit a0f1d042 (`wip/CM2-REBIRTH` fbaf3f14 = main 3b349d2c + SHOPAPPEAL a-c + REBIRTH schema 33); conflicts kept both sides (GameConfig, StockingMode, WorldLabels). Fixes: MarketGoods_Test counts non-special slots, MarketSeason_Test "schema stays 33", winter `supplierSpecialLocked` text, season step 109 (SEASON2-c 108), winter pictures Batches 18-20.
- Plan step 2 done: `MarketGoods.ghostTemplate` used by StockingMode. Amendment 2 reviewed: `MarketGoods.ghostScale` (good by `GoodsScale`, tree as before), ghost pool keyed by season, +1 test `ghostScale matches the placed good`; no schema, remote or money change.
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1808/1808 (plan 1807 + 1).
- Studio: deferred (batch), the chain's final gate: step 109 alone, smoke, full run incl. 106/107, manual ghost check (queue in the backlog). Not run.

## 2026-12-05 CM2-SEASON2-c on wip/CM2-SEASON2 (reviewer, tier L, Studio pending; not on main)
- Winter decor (4 ids with a `season` field, `DecorShop.inSeason`/`seasonItems`, season filter in `isOnSale` before the Studio gate force, so `Decor.Buy` refuses off-season ids as `UnknownItem`; owned and crate items, premium decor and placement are untouched), 3 New Year events (Advent4 ends 2026-12-26, `robuxItems = {}`, no paid product), Advent tile hidden in Winter, winter toast once, radio list switch with an empty `WinterTrackIds`, picture wiring with fallback. `WinterEnabled` stays false, schema stays 33, no new remote.
- Reviewed: Final Accept c7 has tests (13 crate ids, `SaveTolerance.hold` keeps winter crate and placements), REBIRTH test returns winter decor to the crate; countdown values checked by hand (Dec 23 12:00 to Dec 26 00:00 = 216000 s, Dec 20 to Dec 26 = 518400 s; design S9 sets `1798243200`).
- Check: `lune run tools/check.luau --fix` PASS stylua, selene, rojo, tests 1820/1820 (plan 1820).
- Studio: deferred (batch): 109 alone, then smoke + 108, then the full run (SEASON2's final gate) plus the manual forced-Winter phone check. Not run.

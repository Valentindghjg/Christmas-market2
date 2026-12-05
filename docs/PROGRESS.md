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

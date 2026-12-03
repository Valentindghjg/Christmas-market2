# Progress log (archived)

## 2026-12-03 CM2-GOALPOP Amendment b and CM2-SHOPSCROLL Amendments 1-2 reviewed, Studio re-checks (reviewer, main; client fixes after the first Studio FAIL)
- Code: `UiController.client.lua` (slideTween, `finishSlide` via `task.delay`, goalcard hook `shown`/`y`/`restY`), `ShopPanel.client.lua` (`clearRows(hide)`, jumpToken + `land()`, listener gate, `restoreScroll` on Heartbeat x2). Client only: no save, money, remote or server change. check.luau PASS, tests 1460/1460.
- GOALPOP b (Studio, first run FAIL: banner stuck visible, tween frozen): after the fix step 1 PASS twice (rem 6 to 0, at +7 s shown false, visible false, y 94 == restY 94; 1x1 and 1564x730), step 2 PASS once, BLOCKED once (all quest rows claimed). Steps 3-5 open.
- SHOPSCROLL A1+A2 (first run FAIL, 3 real bugs): R0, R1 (end Y 1397, Soon lit), R2 (Y 800 kept), R3 part 2, R4 PASS; R3 part 1 Y 1062 vs the plain header top 1070: the 8 px is `UiTheme.ClipInset` by design, PASS (formula added to the plan). R4 not re-run after A2 (A2 leaves the instant path alone). Open: plan steps 6-7, screenshots; SHOPART6 (d) and PCSETICONS pictures: Studio UiSkins 150/150 TimedOut (known), RC10 live check (6).
- Same batch: CM2-35b step 1 PASS (analyticsdiff diffs 0, checked 31/25/24), step 3 PASS numeric, step 2 BLOCKED (sale helpers runner-internal); CM2-TOASTFIT all BLOCKED (no toast trigger), stays queued.
- Queue and index lines updated; nothing ticked or removed.

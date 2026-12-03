## 2026-12-03 Studio batch at 49ed9e3: CM2-ADVRULES, CM2-ADVREVEAL, CM2-WBCARD, CM2-HUDTILE10 ticked (reviewer, main; code 03a1da3, e0ef52a, 152d21d, 7b4fa3b)
- Check at 49ed9e3 (reviewed earlier): PASS 1464/1464, ui_scan 0. Studio (playtester, 1564x730): smoke 13/13 PASS.
- ADVRULES step 71 14/14 PASS; board Missed 1,2,4,5, Opened 3,6, Locked 7-24, doors 13 and 20 active; crate LimitedTag on AdventSnowman and AdventGingerbreadHut. Not tested: grey tint colour, no Limited on Market items (RC10 live).
- ADVREVEAL steps 1-3 PASS (count-up $437 to $500 at 1.6 s, closes 4.0 s; tap closes at once; double demo gives one card); step 4 PASS by substitute (door 6 already opened: doors 13 and 20 revealed, closed by 5.1 s); step 5 phone BLOCKED (RC10 phone).
- WBCARD desktop 520x260, title, "Let's go!", Row_Stock and Row_Goal 20 px PASS; Row_Quests 15 px is by design (rail row = UiKit.button, plan: rail rows unchanged); phone BLOCKED (RC10 phone).
- HUDTILE10 Shop 70x79, wide 147x57, probe 0 PASS; centring PASS after plan amendment ae488e6 (gui 306.5 + rise 58 = 364.5 vs 365); this also closes the rail-centre part of the UIFIX1 R3 queue item.
- Studio-only test data: save "Reveal Test" (id 4584569287_ae357a0eaa13adca) remains (Save.Delete refused: SaveActive). The four tasks ticked, residuals queued, index renumbered 1..36.

# CM2-UISTYLEAUDIT — UI style audit (findings only)

Planner 2026-12-06. Run by `playtester` (Part B), then `reviewer` (docs, Part C); no implementer (no code, test, model or map change). Everything is decided; if something is missing, stop and report.

## Goal
A table of every UI place without owner/ChatGPT art (code pieces, glyphs, flat frames, missing pictures) plus layout/text faults, desktop and phone, and a Batch 22 draft from it.

## Source of truth
- Backlog row 38j, index row 13 (owner request 2026-12-05, verbatim there).
- Base-chat rulings 2026-12-06 (override row 38j Do (3) and Accept (c)): runs after the update-1 publish; FINDINGS ONLY, no wiring and no layout fixes; fixes become follow-up rows; the art list feeds ONE ChatGPT batch, Batch 22, in the `docs/art/OWNER_UI_PROMPTS.md` format (see Batch 21 there).
- Art origin (`tools/ui/lib/Pipeline.luau`): `UiAssets.Pieces` names `art_*` are owner art (`cut_raw.py`); all others (FIXED_NAMES, the 34 `icon_<key>`) are code-made (`assets/ui/src/ui_v2_svgs.js`) = "Claude art". `UiTheme.PendingArt` / `IconFallback` (UiTheme.lua ~815) = code glyph until uploaded.

## Implementer tier
Tier: M. Reason: multi-screen real-render audit on two viewports; no save, money or validation change.

## Skill checks
- collaboration-mode: every area gets a capture or BLOCKED with the reason; never claim an unopened screen.
- gui: overlap of elements shown together; interactive UI inside the safe insets (phone top 58 px); `TextFits`.
- input: hints match the input (desktop no "Tap"); phone touch targets below 30 px are findings.
- localization: player text not from `Localization.lua` is kind `text`.
- studio-mcp: `execute_luau` is stateless; confirm the Client VM; never edit instances.

## Files
| File | New/Change | Purpose |
|---|---|---|
| docs/PROGRESS.md | Change | Findings entry (C1) |
| docs/art/OWNER_UI_PROMPTS.md | Change | "## Batch 22 (draft, CM2-UISTYLEAUDIT; base chat confirms before the owner sends it)" (C2) |
| docs/CLAUDE_BACKLOG.md, docs/BACKLOG_INDEX.md | Change | C3 |

## Data and config
Viewports: **D** = visible Studio, play viewport >= 720 wide (target 1920x1080; record `probe ""`.viewport). **P** = emulator "CM2 Phone 666x374" (top inset 58). Hidden Studio (602x721, compact) is not D.

Known items (rows marked `known`; no extra capture):
| Item | Status |
|---|---|
| Radio tiles and header (`art_radio_*`) | owed Batch 21, upload PC-57: not in Batch 22 |
| Special trees cards without picture; 7 Batch-17 pictures | owed SHOPART17B / PC-57: not in Batch 22 |
| Village Express card shows the gift-basket picture | owed Batch 17 (`product_DecorVillageExpress`), PC-57: not in Batch 22 |
| The three event trees share one shop picture | Batch 22 candidate (one picture per tree) |
| Decor shop cards on art plates (LIVEFIX1) | look check |
| Winter goods and New Year events (Batches 18-20) | out of scope (`WinterEnabled` false) |
| POLISH-2 items (1)-(21) | not on `main`: reference only |
| 54c (22) Welcome-back card over the radio | repro in B6 18: order, timing, viewport |

## Steps
### Part A: owner prep (before the playtester starts; the orchestrator asks the owner)
1. Update 1 published; Rojo serves this checkout on `main`; Studio free of other agents.
2. Studio visible, side panels collapsed, play viewport >= 1280 wide if possible (>= 720 required); "Pause on exceptions" = Never.
3. Owner switches to the emulator profile when asked (B5, ~2 min). No real clicks needed (hooks open everything).

### Part B: playtester (Studio)
B1. Start Play; smoke run (`runPlaytest` mode `smoke`) once, note SUMMARY. Then choose a save with the tutorial done (the playtester's usual profile).
B2. Discovery (Client VM): list visible GuiButtons per enabled ScreenGui. Open screens with `LocalPlayer.StudioUiHook:Invoke("press", <path>)` or the Studio actions named in B6 (arguments: grep `setStudioAction(` in `src/client`).
B3. Per state in B6: (a) `screen_capture`, ref `D<nn>`/`P<nn>`; (b) `probe "<ScreenGui>"` problems; (c) the B4 scan; close the screen before the next.
B4. Art scan (Client VM, `TARGET` = ScreenGui name):
```lua
local TARGET = "ShopUI"
local pg = game:GetService("Players").LocalPlayer.PlayerGui
local A = require(game:GetService("ReplicatedStorage").Shared.UiAssets)
local byId = {}
for n, p in pairs(A.Pieces) do if p.id ~= 0 then byId[p.id] = n end end
local function shown(g) while g and g:IsA("GuiObject") do if not g.Visible then return false end g = g.Parent end return true end
local seen, out = {}, {}
local sg = pg:FindFirstChild(TARGET)
for _, g in ipairs(sg and sg:GetDescendants() or {}) do
  if g:IsA("GuiObject") and shown(g) and g.AbsoluteSize.X >= 8 then
    local k
    if (g:IsA("ImageLabel") or g:IsA("ImageButton")) and g.Image ~= "" then
      local n = byId[tonumber(string.match(g.Image, "%d+")) or 0] or ("unknown:" .. g.Image)
      if string.sub(n, 1, 4) ~= "art_" then k = "code " .. n end
    elseif (g:IsA("TextLabel") or g:IsA("TextButton")) and #g.Text > 0 and utf8.len(g.Text) and utf8.len(g.Text) <= 2 and string.find(g.Text, "[\128-\255]") then
      k = "glyph " .. g.Text
    elseif g:IsA("Frame") and g.BackgroundTransparency < 0.5 and g.AbsoluteSize.X >= 120 and g.AbsoluteSize.Y >= 60 and not g:FindFirstChildWhichIsA("ImageLabel") then
      k = "flat"
    end
    if k and not seen[k .. g.Name] then seen[k .. g.Name] = true; table.insert(out, k .. " | " .. g:GetFullName()) end
  end
end
return table.concat(out, "\n")
```
Each scan line, checked against the capture, becomes a row (drop it only if the capture shows it covered; say so). One code piece on many screens = one row listing the screens.
B5. Run the screen list on D, then ask the orchestrator for the emulator switch, run it on P.
B6. Screen list (nn = capture number; each "tab" or state is its own capture):
| nn | Screen | Open via | States |
|---|---|---|---|
| 01 | HUD, rail, top bar pills | join | idle |
| 02 | Save picker / Saves | SavePickerUI at join; rail Saves | list, rename row |
| 03 | Shop | rail Shop | every tab, top and bottom of each list |
| 04 | Offer pop-up, Get cash | Get cash in Lot Manager header; OfferUI | shown, short-cash variant if reachable |
| 05 | Purchase toast / celebration | `firstsale` | burst; Robux celebration not triggerable: list its art keys from `PurchaseCelebration.lua` |
| 06 | Lot Manager | `openmanager <tab>` | every tab (Supplier, Pricing, Employees, Land, Analytics, rest), header |
| 07 | Computer tray | `usecomputer` | open |
| 08 | Decor shop, crate | DecorUI, DecorCrateUI | grid top/bottom, crate |
| 09 | Placing bar | `decorplace` | bar with ghost |
| 10 | Layout mode | `layout toggle` | bar, picked item |
| 11 | Stocking bar | `stockghost` | bar |
| 12 | Event shop | EventUI | header, packs |
| 13 | Advent | AdventUI; `advreveal` | board, reveal |
| 14 | Quests, goal card | QuestUI; `goalcard`, `questbadge` | list, card, badge |
| 15 | Tutorial bar | `trail` | bar with hint |
| 16 | Radio, music | `useradio`; MusicUI | window, picked tile |
| 17 | Toasts, notices | `socialtoast`; DecorToastUI, StormUI, ChristmasMarketNotifications | one of each that appears |
| 18 | Welcome / return cards | `returnhooks`; again with the radio open (54c (22) repro) | card; overlap Y/N |
| 19 | VIP prompt / VIP guest toast | Shop VIP card; toast only if it appears | card; toast or BLOCKED |
| 20 | Settings, Team, Find players | rail | each |
| 21 | Rebirth, Community, Plot picker, Join pad, Break area | if reachable | each or BLOCKED |
B7. Report: the raw table, viewports, BLOCKED list, smoke SUMMARY, console errors.

### Part C: reviewer (docs only, after B)
C1. PROGRESS entry with the table, viewports, BLOCKED list; "none found" per empty area.
C2. Batch 22 draft in the Batch 21 format (German "Kurz für dich", file table, one prompt block, "For the agents" with art keys). Sheets: icons and small pictures 6 per sheet, 3×2, 1536×1024 → `icon_sheet_22.png` (then `icon_sheet_22b.png`); product-card pictures one image each 1024×1024 `product_<Key>.png` (as Batch 17); 9-slice plates 2 per sheet 2×1 (as Batch 12). Only Batch 22 = yes rows; no text in images.
C3. Follow-ups (index rule): row `CM2-UISTYLEFIX` (M, `later`, after CM2-POLISH-2) with the layout/text rows not covered by POLISH-2 or SHOPPHONECARD (those get a note there); row `CM2-ART22` (S, `pc`, after Batch 22 is delivered and uploaded) to cut and wire it. Tick 38j.
C4. The orchestrator sends table and draft path to the base chat; PROGRESS names the message.

### Findings table format
| # | Screen | Element (path) | VP (D/P) | Shows now | Kind (art/layout/text) | Proposed fix (should show; art key existing or proposed `art_<file>`) | Batch 22 (yes/no/owed N) | Capture |

### Fallback (viewport or Studio blocked)
- No visible Studio >= 720 wide: run B3 (b)+(c) hidden, and P if possible; art rows still count (viewport-independent); D layout is BLOCKED and goes into CM2-UISTYLEFIX as "desktop layout pass owed".
- No emulator profile: P pass BLOCKED; the hidden 602x721 compact run stands in for compact layout, marked "compact, not phone".
- A screen that no hook or `press` opens: row "BLOCKED: needs real click (owner go)"; the base chat decides on a later click pass.
- Studio unavailable: BLOCKED, no static-only table.

## Tests (headless)
None (docs only).

## Playtest (Studio, via playtester)
Part B; smoke once. No runner step added.

## Acceptance
- D and P covered or BLOCKED (reason), all 21 areas opened or BLOCKED, a capture ref per finding.
- No empty "Proposed fix" cell; "none found" per empty area.
- No code, test, model or instance change; smoke SUMMARY recorded.
- Batch 22 holds only gaps not owed by Batches 17-21; no agent-drawn art.
- C3 rows filed; table handed to the base chat.

## Out of scope
Fixes of any kind, agent art, winter screens, purchases, publication.

# Progress log archive: 2026-12-03 CM2-FAVPROMPT and CM2-INVITE

## 2026-12-03 CM2-FAVPROMPT and CM2-INVITE reviewed and committed (reviewer, main; tier S, no plan; backlog entries)
- Check: `lune run tools/check.luau` PASS stylua, selene, rojo, tests 1492/1492 (+2 FavoritePrompt); ui_scan 0 (implementer).
- FAVPROMPT: pure `FavoritePrompt.shouldPrompt` (step 2, not yet prompted), `UiController` sets pending after a successful claim of step 2, prompts 3 s later once the tutorial gate (TutorialStep Done/Skipped) is open, session flag set before the pcall; no remote, no reward.
- INVITE: Team footer button at the top row, shown only when `CanSendGameInviteAsync` passes (checked on each open), `PromptGameInvite` in a pcall; no remote, no reward. Team `footerHeight` 96 to 148 (third row): phone footer is the right column beside the list (list 80 px, minList 56), desktop list 260 px at full size: accepted as a minor layout consequence.
- Studio: deferred (batch); no money, save or world change. Steps queued in "Studio-Test ausstehend" (goal 2/3 prompt, tutorial wait, invite button visibility, dialog, desktop and 780x281 layout).
- Backlog: both ticked, index rows removed (36 rows).


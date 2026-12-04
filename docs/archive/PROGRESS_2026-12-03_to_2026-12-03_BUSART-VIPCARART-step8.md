## 2026-12-03 CM2-BUSART and CM2-VIPCARART step 8 after the owner upload PC-40 (reviewer, main; art lane, docs and assets only)
- Owner upload 2026-12-03 21:43Z: VillageBus modelAssetId 107942583601407, VipSportsCar 104187184516841, both `asset.json` version 2 with filled `upload` block; `assets/art/rbxm/Vehicles/VillageBus.rbxm` (21351 B) and `VipSportsCar.rbxm` (19922 B) committed in `64e74e8`; `model.blend1` not committed.
- Check: fresh `rojo build release.project.json` then `art.luau verify release.rbxlx`: 137 integrated, 0 pending, 0 failed. `check.luau` not run (no code change; the TRAFFIC implementer was editing `src/` and `tests/` at the same time).
- Studio: not run; the next batched smoke run's step 64 must still PASS (no duplicate ArtAssets). Both tasks ticked, PC-40 done, index rows removed (37 rows).


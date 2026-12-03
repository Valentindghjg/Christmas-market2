# UI-Bilder: Prompts für ChatGPT (Owner, ab 2026-12-03)

Planner 2026-12-03 (DECISION_LOG "2026-12-03 — owner: "Owned" picture, larger supplier rows"); PC-36 in `docs/CLAUDE_BACKLOG.md`; Task CM2-OWNEDART. Weitere UI-Bilderwünsche kommen hier als Batch 13, 14 … dazu (gleiches Format).

## Kurz für dich (Deutsch)
1. Den alten Icon-Chat (Batch 1-11) nehmen, dann passt der Stil von selbst. Sonst zuerst den **Stil-Prompt** aus `docs/art/OWNER_ADVENT_DECOR_PROMPTS.md` schicken und auf "ready" warten.
2. Den Prompt von **Batch 12** unten als einen Block schicken.
3. Das Blatt als **PNG mit transparentem Hintergrund** herunterladen und in `C:\Users\valen\OneDrive\Dokumente\ChatGPT\Christmas Market\assets\ui\raw\` legen. Den Namen, den ChatGPT vergibt, darfst du lassen (wie bei PC-35); der Agent benennt es in `icon_sheet_12.png` um.
4. Prüfen, bevor du speicherst: **kein Text, keine Buchstaben, kein Haken-Wort** auf dem Knopf (das Wort "Owned" schreibt das Spiel selbst darüber); die zwei Bilder stehen nebeneinander mit Abstand. Wenn eins nicht passt: "Redo only item N, keep everything else identical".
5. Im Chat schreiben: "PC-36: Blatt 12 liegt in assets/ui/raw". Danach schickt dir der Chat einen Upload-Befehl (wie PC-33), den du ausführst.
- Bis das Bild da ist, zeigt das Spiel den heutigen braunen "Owned"-Knopf.
- Abgabe für das Release am So 2026-12-06: bis **Sa 2026-12-05 12:00**; später kommt es mit dem ersten Update nach der Werbung.

## Batch 12: "Owned" button and check badge
Sheet `icon_sheet_12.png`, **2×1 grid** (1536×1024, two cells of 768×1024), cut into 2 files, transparent background, no text.
| # | File | What it shows | Used where |
|---|---|---|---|
| 1 | `btn_owned.png` | a wide rounded pill button plate, fresh deep green, glossy top highlight, thin gold rim, chunky darker-green lip at the bottom, the middle plain and empty | the button skin of every owned state; the game writes "Owned" / "Bought" / "Yours!" over it (stretched as a 9-slice, so the middle must stay plain) |
| 2 | `badge_owned.png` | a round green seal with a thin gold rim and a big chunky cream check mark, one small sparkle | the corner badge on an owned shop card's picture |

Prompt (copy as one block):
> Next, one sheet image, 1536×1024, a 2×1 grid of two separate game UI pieces side by side, each centred in its cell with clear empty space between them, same style, transparent background, no text, no letters, no numbers:
> 1. A wide rounded pill-shaped game button plate, about three times as wide as tall, seen straight from the front, fresh deep Christmas green with a glossy highlight along the top, a thin gold rim and a chunky darker-green lip at the bottom edge; the middle of the button is completely plain and empty (no icon, no check mark, no text).
> 2. A round glossy green seal badge seen straight from the front, a thin gold rim, a big chunky cream-white check mark in the middle and one small gold sparkle at its upper right.

## For the agents (English)
- Cutting: `tools/ui` pipeline like CM2-SHOPART6 / CM2-DECOPICS (`cut_raw.py`, ART_NAMES), names `btn_owned`, `badge_owned`; art keys `art_btn_owned` (9-slice: slice fields like `art_btn_green`) and `art_badge_owned`. Raw sheet stays an untracked owner file. Upload is owner-only (PC entry with the command, like PC-37).
- Wiring and the fallback: CM2-OWNEDART in `docs/CLAUDE_BACKLOG.md` and its plan.
